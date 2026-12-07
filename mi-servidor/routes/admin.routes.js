const express = require('express');
const bcrypt = require('bcryptjs');
const pool = require('../db');
const { dbState } = require('../config/server.config');
const { ensureAdmin, logAuditoria } = require('../middlewares/auth.middleware');
const { isValidEmail, isStrongPassword } = require('../utils/validators');
const { inMemoryUsers, getInMemoryUserId } = require('../services/in-memory-store.service');

const router = express.Router();

router.get('/usuarios', async (req, res) => {
  if (!ensureAdmin(req, res)) return;
  try {
    if (dbState.databaseAvailable) {
      const result = await pool.query(
        'SELECT id, nombre, email, role, activo, permisos FROM usuarios ORDER BY id ASC'
      );
      return res.json(result.rows);
    }
    return res.json(
      inMemoryUsers.map(u => ({
        id: u.id,
        nombre: u.nombre,
        email: u.email,
        role: u.role,
        activo: u.activo !== false,
        permisos: u.permisos || []
      }))
    );
  } catch (err) {
    console.error(err.message);
    return res.status(500).json({ message: 'Error en el servidor.' });
  }
});

router.post('/usuarios', async (req, res) => {
  if (!ensureAdmin(req, res)) return;
  const { nombre, email, password, role, permisos } = req.body ?? {};
  if (!nombre || !email || !password || !role) {
    return res.status(400).json({ message: 'Nombre, correo, contraseña y rol son obligatorios.' });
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
    const passwordHash = await bcrypt.hash(String(password), 10);
    const perms = permisos || [];
    const adminUserEmail = String(req.headers['x-user-email'] || 'admin@aegis.com').trim().toLowerCase();

    if (dbState.databaseAvailable) {
      const existing = await pool.query('SELECT id FROM usuarios WHERE email = $1', [normalizedEmail]);
      if (existing.rowCount > 0) {
        return res.status(409).json({ message: 'El correo ya está registrado.' });
      }
      await pool.query(
        'INSERT INTO usuarios (nombre, email, role, password_hash, permisos) VALUES ($1, $2, $3, $4, $5)',
        [String(nombre).trim(), normalizedEmail, role, passwordHash, perms]
      );
      await logAuditoria(adminUserEmail, req, `Alta de usuario (Email: ${normalizedEmail}, Rol: ${role})`);
      return res.status(201).json({ message: 'Usuario creado exitosamente.' });
    }
    const existing = inMemoryUsers.find(u => u.email === normalizedEmail);
    if (existing) {
      return res.status(409).json({ message: 'El correo ya está registrado.' });
    }
    inMemoryUsers.push({
      id: getInMemoryUserId(),
      nombre: String(nombre).trim(),
      email: normalizedEmail,
      role,
      passwordHash,
      activo: true,
      permisos: perms
    });
    await logAuditoria(adminUserEmail, req, `Alta de usuario local (Email: ${normalizedEmail}, Rol: ${role})`);
    return res.status(201).json({ message: 'Usuario creado exitosamente.' });
  } catch (err) {
    console.error(err.message);
    return res.status(500).json({ message: 'Error en el servidor.' });
  }
});

router.put('/usuarios/:id', async (req, res) => {
  if (!ensureAdmin(req, res)) return;
  const userId = Number(req.params.id);
  const { nombre, role, activo, permisos } = req.body ?? {};
  const adminUserEmail = String(req.headers['x-user-email'] || 'admin@aegis.com').trim().toLowerCase();

  try {
    if (dbState.databaseAvailable) {
      const oldRes = await pool.query('SELECT nombre, role, activo, email FROM usuarios WHERE id = $1', [userId]);
      if (oldRes.rowCount === 0) {
        return res.status(404).json({ message: 'Usuario no encontrado.' });
      }
      const old = oldRes.rows[0];
      
      await pool.query(
        'UPDATE usuarios SET nombre = $1, role = $2, activo = $3, permisos = $4 WHERE id = $5',
        [String(nombre).trim(), role, activo, permisos || [], userId]
      );

      let auditMsg = `Edición de usuario (${old.email})`;
      if (old.role !== role) auditMsg += ` (Cambio de rol: ${old.role} -> ${role})`;
      if (old.activo !== activo) auditMsg += ` (Estado activo: ${old.activo} -> ${activo})`;
      
      await logAuditoria(adminUserEmail, req, auditMsg);
      return res.json({ message: 'Usuario actualizado correctamente.' });
    }
    const user = inMemoryUsers.find(u => u.id === userId);
    if (!user) {
      return res.status(404).json({ message: 'Usuario no encontrado.' });
    }
    user.nombre = String(nombre).trim();
    user.role = role;
    user.activo = activo;
    user.permisos = permisos || [];
    await logAuditoria(adminUserEmail, req, `Edición de usuario local (${user.email})`);
    return res.json({ message: 'Usuario actualizado correctamente.' });
  } catch (err) {
    console.error(err.message);
    return res.status(500).json({ message: 'Error en el servidor.' });
  }
});

router.delete('/usuarios/:id', async (req, res) => {
  if (!ensureAdmin(req, res)) return;
  const userId = Number(req.params.id);
  const adminUserEmail = String(req.headers['x-user-email'] || 'admin@aegis.com').trim().toLowerCase();

  try {
    if (dbState.databaseAvailable) {
      const oldRes = await pool.query('SELECT email FROM usuarios WHERE id = $1', [userId]);
      if (oldRes.rowCount === 0) {
        return res.status(404).json({ message: 'Usuario no encontrado.' });
      }
      await pool.query('UPDATE usuarios SET activo = false WHERE id = $1', [userId]);
      await logAuditoria(adminUserEmail, req, `Eliminación lógica de usuario (${oldRes.rows[0].email})`);
      return res.json({ message: 'Usuario desactivado lógicamente.' });
    }
    const user = inMemoryUsers.find(u => u.id === userId);
    if (!user) {
      return res.status(404).json({ message: 'Usuario no encontrado.' });
    }
    user.activo = false;
    await logAuditoria(adminUserEmail, req, `Eliminación lógica de usuario local (${user.email})`);
    return res.json({ message: 'Usuario desactivado lógicamente.' });
  } catch (err) {
    console.error(err.message);
    return res.status(500).json({ message: 'Error en el servidor.' });
  }
});

router.put('/usuarios/:id/password', async (req, res) => {
  if (!ensureAdmin(req, res)) return;
  const userId = Number(req.params.id);
  const { newPassword } = req.body ?? {};
  const adminUserEmail = String(req.headers['x-user-email'] || 'admin@aegis.com').trim().toLowerCase();

  if (!newPassword || !isStrongPassword(newPassword)) {
    return res.status(400).json({ message: 'La contraseña nueva no cumple con las políticas de seguridad.' });
  }

  try {
    const newHash = await bcrypt.hash(String(newPassword), 10);
    if (dbState.databaseAvailable) {
      const oldRes = await pool.query('SELECT email FROM usuarios WHERE id = $1', [userId]);
      if (oldRes.rowCount === 0) {
        return res.status(404).json({ message: 'Usuario no encontrado.' });
      }
      await pool.query('UPDATE usuarios SET password_hash = $1 WHERE id = $2', [newHash, userId]);
      await logAuditoria(adminUserEmail, req, `Restablecimiento de contraseña de usuario (${oldRes.rows[0].email})`);
      return res.json({ message: 'Contraseña restablecida exitosamente.' });
    }
    const user = inMemoryUsers.find(u => u.id === userId);
    if (!user) {
      return res.status(404).json({ message: 'Usuario no encontrado.' });
    }
    user.passwordHash = newHash;
    await logAuditoria(adminUserEmail, req, `Restablecimiento de contraseña de usuario local (${user.email})`);
    return res.json({ message: 'Contraseña restablecida exitosamente.' });
  } catch (err) {
    console.error(err.message);
    return res.status(500).json({ message: 'Error en el servidor.' });
  }
});

router.get('/bitacora', async (req, res) => {
  if (!ensureAdmin(req, res)) return;
  try {
    if (dbState.databaseAvailable) {
      const result = await pool.query(
        'SELECT id, usuario, fecha::text, hora::text, ip_address, accion FROM bitacora ORDER BY id DESC LIMIT 100'
      );
      return res.json(result.rows);
    }
    return res.json([]);
  } catch (err) {
    console.error(err.message);
    return res.status(500).json({ message: 'Error en el servidor.' });
  }
});

module.exports = router;
