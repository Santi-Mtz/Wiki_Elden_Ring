const express = require('express');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const QRCode = require('qrcode');
const { generateSecret, generateURI, verifySync } = require('otplib');
const pool = require('../db');
const { adminEmail, jwtSecret, dbState } = require('../config/server.config');
const { logAuditoria } = require('../middlewares/auth.middleware');
const { isValidEmail, isStrongPassword, buildSessionUser } = require('../utils/validators');
const {
  inMemoryUsers,
  mfaLoginChallenges,
  createMfaChallenge,
  readMfaChallenge
} = require('../services/in-memory-store.service');

const router = express.Router();

router.post('/register', async (req, res) => {
  const { nombre, email, password } = req.body ?? {};
  if (!nombre || !email || !password) {
    return res.status(400).json({ message: 'Nombre, correo y contraseña son obligatorios.' });
  }

  if (!isValidEmail(email)) {
    return res.status(400).json({ message: 'Correo electrónico no válido.' });
  }

  if (!isStrongPassword(password)) {
    return res.status(400).json({
      message: 'La contraseña debe tener al menos 8 caracteres e incluir mayúsculas, minúsculas, números y caracteres especiales.'
    });
  }

  try {
    const normalizedEmail = String(email).trim().toLowerCase();
    const role = normalizedEmail === adminEmail ? 'admin' : 'user';
    const passwordHash = await bcrypt.hash(String(password), 10);

    if (dbState.databaseAvailable) {
      const existing = await pool.query('SELECT id FROM usuarios WHERE email = $1', [normalizedEmail]);
      if (existing.rowCount > 0) {
        return res.status(409).json({ message: 'El correo ya está registrado.' });
      }

      const result = await pool.query(
        'INSERT INTO usuarios (nombre, email, role, password_hash) VALUES ($1, $2, $3, $4) RETURNING id, nombre, email, role, mfa_enabled',
        [String(nombre).trim(), normalizedEmail, role, passwordHash]
      );

      await logAuditoria(normalizedEmail, req, 'Registro de usuario');

      return res.status(201).json({
        message: 'Registro completado.',
        user: buildSessionUser(result.rows[0])
      });
    }

    const existingMemoryUser = inMemoryUsers.find((user) => user.email === normalizedEmail);
    if (existingMemoryUser) {
      return res.status(409).json({ message: 'El correo ya está registrado.' });
    }

    const memoryUser = {
      id: Date.now(),
      nombre: String(nombre).trim(),
      email: normalizedEmail,
      role,
      passwordHash,
      mfa_enabled: false,
      mfa_secret: null,
      mfa_temp_secret: null,
      activo: true
    };
    inMemoryUsers.push(memoryUser);
    await logAuditoria(normalizedEmail, req, 'Registro de usuario (modo local)');

    return res.status(201).json({
      message: 'Registro completado (modo local).',
      user: buildSessionUser(memoryUser)
    });
  } catch (err) {
    console.error(err.message);
    return res.status(500).json({ message: 'Error en el servidor.' });
  }
});

router.post('/login', async (req, res) => {
  const { email, password } = req.body ?? {};
  if (!email || !password) {
    return res.status(400).json({ message: 'Correo y contraseña son obligatorios.' });
  }

  try {
    const normalizedEmail = String(email).trim().toLowerCase();
    if (dbState.databaseAvailable) {
      const result = await pool.query(
        'SELECT id, nombre, email, role, password_hash, mfa_enabled, mfa_secret, activo, intentos_fallidos, bloqueado_hasta FROM usuarios WHERE email = $1',
        [normalizedEmail]
      );

      if (result.rowCount === 0) {
        return res.status(401).json({ message: 'Credenciales incorrectas.' });
      }

      const user = result.rows[0];

      if (!user.activo) {
        await logAuditoria(normalizedEmail, req, 'Intento de ingreso (cuenta desactivada)');
        return res.status(403).json({ message: 'Tu cuenta ha sido desactivada por el administrador.' });
      }

      if (user.bloqueado_hasta && new Date(user.bloqueado_hasta) > new Date()) {
        const remaining = Math.ceil((new Date(user.bloqueado_hasta).getTime() - Date.now()) / 60000);
        await logAuditoria(normalizedEmail, req, 'Intento de ingreso (cuenta bloqueada temporalmente)');
        return res.status(403).json({ message: `Esta cuenta está bloqueada temporalmente. Intente nuevamente en ${remaining} minutos.` });
      }

      const isMatch = await bcrypt.compare(String(password), user.password_hash);
      if (!isMatch) {
        const attempts = (user.intentos_fallidos || 0) + 1;
        let lockUntil = null;
        let msg = 'Credenciales incorrectas.';
        
        if (attempts >= 3) {
          lockUntil = new Date(Date.now() + 15 * 60 * 1000);
          await pool.query(
            'UPDATE usuarios SET intentos_fallidos = $1, bloqueado_hasta = $2 WHERE id = $3',
            [attempts, lockUntil, user.id]
          );
          await logAuditoria(normalizedEmail, req, 'Bloqueo temporal de cuenta por intentos fallidos');
          msg = 'Credenciales incorrectas. La cuenta ha sido bloqueada temporalmente por 15 minutos.';
        } else {
          await pool.query(
            'UPDATE usuarios SET intentos_fallidos = $1 WHERE id = $2',
            [attempts, user.id]
          );
          await logAuditoria(normalizedEmail, req, 'Intento fallido de inicio de sesión');
        }
        return res.status(401).json({ message: msg });
      }

      await pool.query(
        'UPDATE usuarios SET intentos_fallidos = 0, bloqueado_hasta = NULL WHERE id = $1',
        [user.id]
      );

      if (user.mfa_enabled && user.mfa_secret) {
        return res.json({
          message: 'Se requiere verificación de dos pasos.',
          mfaRequired: true,
          mfaToken: createMfaChallenge(user.id)
        });
      }

      await logAuditoria(normalizedEmail, req, 'Inicio de sesión');
      const token = jwt.sign({ id: user.id, email: user.email, role: user.role }, jwtSecret, { expiresIn: '24h' });
      return res.json({
        message: 'Inicio de sesión exitoso.',
        user: buildSessionUser(user),
        token: token
      });
    }

    const user = inMemoryUsers.find((item) => item.email === normalizedEmail);
    if (!user) {
      return res.status(401).json({ message: 'Credenciales incorrectas.' });
    }

    if (user.activo === false) {
      return res.status(403).json({ message: 'Tu cuenta ha sido desactivada por el administrador.' });
    }

    const isMatch = await bcrypt.compare(String(password), user.passwordHash);
    if (!isMatch) {
      await logAuditoria(normalizedEmail, req, 'Intento fallido de inicio de sesión (modo local)');
      return res.status(401).json({ message: 'Credenciales incorrectas.' });
    }

    if (user.mfa_enabled && user.mfa_secret) {
      return res.json({
        message: 'Se requiere verificación de dos pasos.',
        mfaRequired: true,
        mfaToken: createMfaChallenge(user.id)
      });
    }

    await logAuditoria(normalizedEmail, req, 'Inicio de sesión (modo local)');
    const token = jwt.sign({ id: user.id, email: user.email, role: user.role || 'user' }, jwtSecret, { expiresIn: '24h' });
    return res.json({
      message: 'Inicio de sesión exitoso (modo local).',
      user: buildSessionUser(user),
      token: token
    });
  } catch (err) {
    console.error(err.message);
    return res.status(500).json({ message: 'Error en el servidor.' });
  }
});

router.post('/mfa/login/verify', async (req, res) => {
  const { mfaToken, code } = req.body ?? {};
  if (!mfaToken || !code) {
    return res.status(400).json({ message: 'Token MFA y código son obligatorios.' });
  }

  try {
    const challenge = readMfaChallenge(String(mfaToken));
    if (!challenge) {
      return res.status(401).json({ message: 'El desafío MFA expiró o no es válido.' });
    }

    if (dbState.databaseAvailable) {
      const result = await pool.query(
        'SELECT id, nombre, email, role, mfa_enabled, mfa_secret FROM usuarios WHERE id = $1',
        [challenge.userId]
      );

      if (result.rowCount === 0) {
        return res.status(404).json({ message: 'Usuario no encontrado.' });
      }

      const user = result.rows[0];
      if (!user.mfa_enabled || !user.mfa_secret) {
        return res.status(400).json({ message: 'El usuario no tiene MFA habilitado.' });
      }

      const verifyResult = verifySync({ token: String(code).trim(), secret: user.mfa_secret, window: 1, step: 30 });
      if (!verifyResult?.valid) {
        await logAuditoria(user.email, req, 'Intento de inicio de sesión fallido (MFA inválido)');
        return res.status(401).json({ message: 'Código de verificación inválido.' });
      }

      mfaLoginChallenges.delete(String(mfaToken));
      await logAuditoria(user.email, req, 'Inicio de sesión (MFA verificado)');
      const token = jwt.sign({ id: user.id, email: user.email, role: user.role }, jwtSecret, { expiresIn: '24h' });
      return res.json({
        message: 'Inicio de sesión exitoso con MFA.',
        user: buildSessionUser(user),
        token: token
      });
    }

    const user = inMemoryUsers.find((item) => item.id === challenge.userId);
    if (!user) {
      return res.status(404).json({ message: 'Usuario no encontrado.' });
    }

    if (!user.mfa_enabled || !user.mfa_secret) {
      return res.status(400).json({ message: 'El usuario no tiene MFA habilitado.' });
    }

    const verifyResult = verifySync({ token: String(code).trim(), secret: user.mfa_secret, window: 1, step: 30 });
    if (!verifyResult?.valid) {
      await logAuditoria(user.email, req, 'Intento de inicio de sesión fallido (MFA inválido, local)');
      return res.status(401).json({ message: 'Código de verificación inválido.' });
    }

    mfaLoginChallenges.delete(String(mfaToken));
    await logAuditoria(user.email, req, 'Inicio de sesión (MFA verificado, local)');
    const token = jwt.sign({ id: user.id, email: user.email, role: user.role || 'user' }, jwtSecret, { expiresIn: '24h' });
    return res.json({
      message: 'Inicio de sesión exitoso con MFA (modo local).',
      user: buildSessionUser(user),
      token: token
    });
  } catch (err) {
    console.error(err.message);
    return res.status(500).json({ message: 'Error en el servidor.' });
  }
});

router.get('/mfa/status/:userId', async (req, res) => {
  const userId = Number(req.params.userId);
  if (!Number.isFinite(userId) || userId <= 0) {
    return res.status(400).json({ message: 'ID de usuario inválido.' });
  }

  try {
    if (dbState.databaseAvailable) {
      const result = await pool.query('SELECT mfa_enabled FROM usuarios WHERE id = $1', [userId]);
      if (result.rowCount === 0) {
        return res.status(404).json({ message: 'Usuario no encontrado.' });
      }

      return res.json({ mfaEnabled: Boolean(result.rows[0].mfa_enabled) });
    }

    const user = inMemoryUsers.find((item) => item.id === userId);
    if (!user) {
      return res.status(404).json({ message: 'Usuario no encontrado.' });
    }

    return res.json({ mfaEnabled: Boolean(user.mfa_enabled) });
  } catch (err) {
    console.error(err.message);
    return res.status(500).json({ message: 'Error en el servidor.' });
  }
});

router.post('/mfa/setup/start', async (req, res) => {
  const { userId } = req.body ?? {};
  const numericUserId = Number(userId);
  if (!Number.isFinite(numericUserId) || numericUserId <= 0) {
    return res.status(400).json({ message: 'ID de usuario inválido.' });
  }

  try {
    const secret = generateSecret();

    if (dbState.databaseAvailable) {
      const userResult = await pool.query('SELECT id, email, mfa_enabled FROM usuarios WHERE id = $1', [numericUserId]);
      if (userResult.rowCount === 0) {
        return res.status(404).json({ message: 'Usuario no encontrado.' });
      }

      if (userResult.rows[0].mfa_enabled) {
        return res.status(409).json({ message: 'MFA ya está habilitado para este usuario.' });
      }

      await pool.query('UPDATE usuarios SET mfa_temp_secret = $1 WHERE id = $2', [secret, numericUserId]);
      const otpAuthUrl = generateURI({
        secret,
        issuer: 'AEGIS Wiki',
        label: userResult.rows[0].email,
        step: 30,
        digits: 6
      });
      const qrImageDataUrl = await QRCode.toDataURL(otpAuthUrl);

      return res.json({ message: 'Escanea el QR y confirma con un código.', qrImageDataUrl, otpAuthUrl });
    }

    const user = inMemoryUsers.find((item) => item.id === numericUserId);
    if (!user) {
      return res.status(404).json({ message: 'Usuario no encontrado.' });
    }

    if (user.mfa_enabled) {
      return res.status(409).json({ message: 'MFA ya está habilitado para este usuario.' });
    }

    user.mfa_temp_secret = secret;
    const otpAuthUrl = generateURI({
      secret,
      issuer: 'AEGIS Wiki',
      label: user.email,
      step: 30,
      digits: 6
    });
    const qrImageDataUrl = await QRCode.toDataURL(otpAuthUrl);
    return res.json({ message: 'Escanea el QR y confirma con un código.', qrImageDataUrl, otpAuthUrl });
  } catch (err) {
    console.error(err.message);
    return res.status(500).json({ message: 'Error en el servidor.' });
  }
});

router.post('/mfa/setup/confirm', async (req, res) => {
  const { userId, code } = req.body ?? {};
  const numericUserId = Number(userId);
  if (!Number.isFinite(numericUserId) || numericUserId <= 0 || !code) {
    return res.status(400).json({ message: 'ID de usuario y código son obligatorios.' });
  }

  try {
    if (dbState.databaseAvailable) {
      const userResult = await pool.query(
        'SELECT mfa_temp_secret, mfa_enabled FROM usuarios WHERE id = $1',
        [numericUserId]
      );

      if (userResult.rowCount === 0) {
        return res.status(404).json({ message: 'Usuario no encontrado.' });
      }

      const user = userResult.rows[0];
      if (user.mfa_enabled) {
        return res.status(409).json({ message: 'MFA ya está habilitado para este usuario.' });
      }

      if (!user.mfa_temp_secret) {
        return res.status(400).json({ message: 'No hay un proceso de configuración MFA activo.' });
      }

      const verifyResult = verifySync({ token: String(code).trim(), secret: user.mfa_temp_secret, window: 1, step: 30 });
      if (!verifyResult?.valid) {
        return res.status(401).json({ message: 'Código de verificación inválido.' });
      }

      await pool.query(
        'UPDATE usuarios SET mfa_enabled = TRUE, mfa_secret = mfa_temp_secret, mfa_temp_secret = NULL WHERE id = $1',
        [numericUserId]
      );

      return res.json({ message: 'MFA activado correctamente.', mfaEnabled: true });
    }

    const user = inMemoryUsers.find((item) => item.id === numericUserId);
    if (!user) {
      return res.status(404).json({ message: 'Usuario no encontrado.' });
    }

    if (user.mfa_enabled) {
      return res.status(409).json({ message: 'MFA ya está habilitado para este usuario.' });
    }

    if (!user.mfa_temp_secret) {
      return res.status(400).json({ message: 'No hay un proceso de configuración MFA activo.' });
    }

    const verifyResult = verifySync({ token: String(code).trim(), secret: user.mfa_temp_secret, window: 1, step: 30 });
    if (!verifyResult?.valid) {
      return res.status(401).json({ message: 'Código de verificación inválido.' });
    }

    user.mfa_enabled = true;
    user.mfa_secret = user.mfa_temp_secret;
    user.mfa_temp_secret = null;
    return res.json({ message: 'MFA activado correctamente (modo local).', mfaEnabled: true });
  } catch (err) {
    console.error(err.message);
    return res.status(500).json({ message: 'Error en el servidor.' });
  }
});

router.post('/mfa/disable', async (req, res) => {
  const { userId, code } = req.body ?? {};
  const numericUserId = Number(userId);
  if (!Number.isFinite(numericUserId) || numericUserId <= 0 || !code) {
    return res.status(400).json({ message: 'ID de usuario y código son obligatorios.' });
  }

  try {
    if (dbState.databaseAvailable) {
      const userResult = await pool.query('SELECT mfa_enabled, mfa_secret FROM usuarios WHERE id = $1', [numericUserId]);
      if (userResult.rowCount === 0) {
        return res.status(404).json({ message: 'Usuario no encontrado.' });
      }

      const user = userResult.rows[0];
      if (!user.mfa_enabled || !user.mfa_secret) {
        return res.status(400).json({ message: 'MFA no está habilitado para este usuario.' });
      }

      const verifyResult = verifySync({ token: String(code).trim(), secret: user.mfa_secret, window: 1, step: 30 });
      if (!verifyResult?.valid) {
        return res.status(401).json({ message: 'Código de verificación inválido.' });
      }

      await pool.query('UPDATE usuarios SET mfa_enabled = FALSE, mfa_secret = NULL, mfa_temp_secret = NULL WHERE id = $1', [numericUserId]);
      return res.json({ message: 'MFA desactivado correctamente.', mfaEnabled: false });
    }

    const user = inMemoryUsers.find((item) => item.id === numericUserId);
    if (!user) {
      return res.status(404).json({ message: 'Usuario no encontrado.' });
    }

    if (!user.mfa_enabled || !user.mfa_secret) {
      return res.status(400).json({ message: 'MFA no está habilitado para este usuario.' });
    }

    const verifyResult = verifySync({ token: String(code).trim(), secret: user.mfa_secret, window: 1, step: 30 });
    if (!verifyResult?.valid) {
      return res.status(401).json({ message: 'Código de verificación inválido.' });
    }

    user.mfa_enabled = false;
    user.mfa_secret = null;
    user.mfa_temp_secret = null;
    return res.json({ message: 'MFA desactivado correctamente (modo local).', mfaEnabled: false });
  } catch (err) {
    console.error(err.message);
    return res.status(500).json({ message: 'Error en el servidor.' });
  }
});

router.post('/logout', async (req, res) => {
  const { email } = req.body ?? {};
  if (email) {
    await logAuditoria(email, req, 'Cierre de sesión');
  }
  return res.json({ message: 'Sesión cerrada.' });
});

router.put('/profile', async (req, res) => {
  const { id, nombre, email } = req.body ?? {};
  if (!id || !nombre) {
    return res.status(400).json({ message: 'ID y nombre son obligatorios.' });
  }
  try {
    if (dbState.databaseAvailable) {
      await pool.query(
        'UPDATE usuarios SET nombre = $1 WHERE id = $2',
        [String(nombre).trim(), id]
      );
      await logAuditoria(email, req, `Edición de perfil (Cambio de nombre: ${nombre})`);
      return res.json({ message: 'Perfil actualizado correctamente.' });
    }
    const user = inMemoryUsers.find((item) => item.id === id);
    if (user) {
      user.nombre = String(nombre).trim();
    }
    await logAuditoria(email, req, `Edición de perfil local (nombre: ${nombre})`);
    return res.json({ message: 'Perfil actualizado correctamente.' });
  } catch (err) {
    console.error(err.message);
    return res.status(500).json({ message: 'Error en el servidor.' });
  }
});

router.put('/password', async (req, res) => {
  const { id, email, oldPassword, newPassword } = req.body ?? {};
  if (!id || !oldPassword || !newPassword) {
    return res.status(400).json({ message: 'Todos los campos son obligatorios.' });
  }
  if (!isStrongPassword(newPassword)) {
    return res.status(400).json({
      message: 'La contraseña nueva no cumple con las políticas de seguridad (mínimo 8 caracteres, mayúscula, minúscula, número y símbolo).'
    });
  }
  try {
    if (dbState.databaseAvailable) {
      const result = await pool.query(
        'SELECT password_hash FROM usuarios WHERE id = $1',
        [id]
      );
      if (result.rowCount === 0) {
        return res.status(404).json({ message: 'Usuario no encontrado.' });
      }
      const user = result.rows[0];
      const isMatch = await bcrypt.compare(String(oldPassword), user.password_hash);
      if (!isMatch) {
        await logAuditoria(email, req, 'Intento fallido de cambio de contraseña (clave actual errónea)');
        return res.status(401).json({ message: 'La contraseña actual es incorrecta.' });
      }
      const newHash = await bcrypt.hash(String(newPassword), 10);
      await pool.query(
        'UPDATE usuarios SET password_hash = $1 WHERE id = $2',
        [newHash, id]
      );
      await logAuditoria(email, req, 'Cambio de contraseña');
      return res.json({ message: 'Contraseña actualizada correctamente.' });
    }
    const user = inMemoryUsers.find((item) => item.id === id);
    if (!user) {
      return res.status(404).json({ message: 'Usuario no encontrado.' });
    }
    const isMatch = await bcrypt.compare(String(oldPassword), user.passwordHash);
    if (!isMatch) {
      await logAuditoria(email, req, 'Intento fallido de cambio de contraseña (local, clave actual errónea)');
      return res.status(401).json({ message: 'La contraseña actual es incorrecta.' });
    }
    const newHash = await bcrypt.hash(String(newPassword), 10);
    user.passwordHash = newHash;
    await logAuditoria(email, req, 'Cambio de contraseña (local)');
    return res.json({ message: 'Contraseña actualizada correctamente.' });
  } catch (err) {
    console.error(err.message);
    return res.status(500).json({ message: 'Error en el servidor.' });
  }
});

module.exports = router;
