const express = require('express');
const jwt = require('jsonwebtoken');
const pool = require('../db');
const { jwtSecret, adminEmail, dbState } = require('../config/server.config');
const { logAuditoria } = require('../middlewares/auth.middleware');

const router = express.Router();

// Conjunto de clientes conectados por Server-Sent Events (SSE) para difusión en tiempo real
const incidenciasSseClients = new Set();

/**
 * Difunde una notificación de cambio de incidencias a todos los clientes móviles conectados
 */
function broadcastIncidencias(event, data) {
  const payload = JSON.stringify({ event, data, timestamp: new Date().toISOString() });
  for (const client of incidenciasSseClients) {
    try {
      client.write(`data: ${payload}\n\n`);
    } catch (e) {
      console.error('Error al emitir SSE de incidencia:', e.message);
    }
  }
}

/**
 * Middleware de extracción y autenticación de token JWT
 */
function authenticateUser(req, res, next) {
  const authHeader = req.headers['authorization'];
  const token = authHeader && authHeader.split(' ')[1];

  if (!token) {
    return res.status(401).json({ message: 'No autorizado. Se requiere token de sesión.' });
  }

  try {
    const decoded = jwt.verify(token, jwtSecret);
    req.user = decoded;
    next();
  } catch (err) {
    return res.status(403).json({ message: 'Token de sesión inválido o expirado.' });
  }
}

// -------------------------------------------------------------
// 1. CANAL SSE: Sincronización en tiempo real entre dispositivos
// -------------------------------------------------------------
router.get('/api/incidencias/events', (req, res) => {
  res.setHeader('Content-Type', 'text/event-stream');
  res.setHeader('Cache-Control', 'no-cache');
  res.setHeader('Connection', 'keep-alive');
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.flushHeaders();

  incidenciasSseClients.add(res);
  res.write(`data: ${JSON.stringify({ event: 'connected', clientsCount: incidenciasSseClients.size, timestamp: new Date().toISOString() })}\n\n`);

  req.on('close', () => {
    incidenciasSseClients.delete(res);
  });
});

// -------------------------------------------------------------
// 2. CONSULTA DE INCIDENCIAS (Filtrado según Rol)
//    - admin: ve todas las incidencias de la empresa
//    - user: ve únicamente sus propios reportes de fallas
// -------------------------------------------------------------
router.get('/api/incidencias', authenticateUser, async (req, res) => {
  try {
    const isAdmin = req.user.role === 'admin' || req.user.email === adminEmail;
    let query;
    let params = [];

    if (isAdmin) {
      query = `SELECT * FROM incidencias ORDER BY updated_at DESC`;
    } else {
      query = `SELECT * FROM incidencias WHERE LOWER(usuario_email) = LOWER($1) ORDER BY updated_at DESC`;
      params = [req.user.email];
    }

    const result = await pool.query(query, params);
    return res.json({
      role: req.user.role,
      userEmail: req.user.email,
      total: result.rowCount,
      incidencias: result.rows
    });
  } catch (err) {
    console.error('Error al consultar incidencias en Neon:', err.message);
    return res.status(500).json({ message: 'Error interno al consultar base de datos en Neon Cloud.' });
  }
});

// -------------------------------------------------------------
// 3. REPORTE DE INCIDENCIA (Cualquier usuario autenticado)
// -------------------------------------------------------------
router.post('/api/incidencias', authenticateUser, async (req, res) => {
  const { titulo, descripcion, prioridad, dispositivo_origen } = req.body ?? {};

  if (!titulo || !String(titulo).trim()) {
    return res.status(400).json({ message: 'El título del reporte es obligatorio.' });
  }
  if (!descripcion || !String(descripcion).trim()) {
    return res.status(400).json({ message: 'La descripción del reporte es obligatoria.' });
  }

  const cleanPrioridad = ['Baja', 'Media', 'Alta', 'Crítica'].includes(prioridad) ? prioridad : 'Media';
  const cleanDispositivo = String(dispositivo_origen || 'Dispositivo Móvil').trim();
  const idGenerado = `INC-${Date.now().toString().slice(-6)}-${Math.floor(100 + Math.random() * 900)}`;

  try {
    const result = await pool.query(`
      INSERT INTO incidencias (
        id, titulo, descripcion, prioridad, estado, asignado_a,
        dispositivo_origen, usuario_email, usuario_nombre, version, created_at, updated_at
      ) VALUES ($1, $2, $3, $4, 'Abierta', 'Sin Asignar', $5, $6, $7, 1, NOW(), NOW())
      RETURNING *;
    `, [
      idGenerado,
      String(titulo).trim(),
      String(descripcion).trim(),
      cleanPrioridad,
      cleanDispositivo,
      req.user.email,
      req.user.nombre || req.user.email.split('@')[0]
    ]);

    const nuevaIncidencia = result.rows[0];
    await logAuditoria(req.user.email, req, `Reporte de incidencia creada: ${idGenerado}`);

    // Propagar evento en tiempo real a todos los demás dispositivos suscritos
    broadcastIncidencias('incidencia_creada', nuevaIncidencia);

    return res.status(201).json({
      message: 'Incidencia reportada exitosamente en Neon Cloud.',
      incidencia: nuevaIncidencia
    });
  } catch (err) {
    console.error('Error al registrar incidencia en Neon:', err.message);
    return res.status(500).json({ message: 'Error al registrar incidencia en base de datos remota.' });
  }
});

// -------------------------------------------------------------
// 4. ACTUALIZACIÓN CON CONTROL DE CONCURRENCIA OPTIMISTA (OCC)
//    - Exclusivo de Administrador / Soporte Técnico
//    - Verifica que "version" coincida para evitar sobreescritura accidental
// -------------------------------------------------------------
router.put('/api/incidencias/:id', authenticateUser, async (req, res) => {
  const isAdmin = req.user.role === 'admin' || req.user.email === adminEmail;
  if (!isAdmin) {
    return res.status(403).json({ message: 'Acceso denegado. Solo administradores pueden gestionar estados de incidencias.' });
  }

  const { id } = req.params;
  const { titulo, descripcion, estado, prioridad, asignado_a, notas_resolucion, version, dispositivo_origen } = req.body ?? {};

  if (version === undefined || version === null) {
    return res.status(400).json({ message: 'El campo "version" es obligatorio para control de concurrencia optimista.' });
  }

  const cleanDispositivo = String(dispositivo_origen || 'Dispositivo Admin').trim();

  try {
    // Intento de actualización atómica condicionada al número de versión recibido
    const updateResult = await pool.query(`
      UPDATE incidencias
      SET
        titulo = COALESCE($1, titulo),
        descripcion = COALESCE($2, descripcion),
        estado = COALESCE($3, estado),
        prioridad = COALESCE($4, prioridad),
        asignado_a = COALESCE($5, asignado_a),
        notas_resolucion = COALESCE($6, notas_resolucion),
        dispositivo_origen = $7,
        version = version + 1,
        updated_at = NOW()
      WHERE id = $8 AND version = $9
      RETURNING *;
    `, [
      titulo,
      descripcion,
      estado,
      prioridad,
      asignado_a,
      notas_resolucion,
      cleanDispositivo,
      id,
      Number(version)
    ]);

    // Si rowCount === 0 significa que la versión ya no coincide (otro usuario modificó el registro)
    if (updateResult.rowCount === 0) {
      const actualCheck = await pool.query('SELECT * FROM incidencias WHERE id = $1', [id]);
      if (actualCheck.rowCount === 0) {
        return res.status(404).json({ message: 'La incidencia no existe.' });
      }

      const registroActual = actualCheck.rows[0];
      return res.status(409).json({
        error: 'CONFLICT_DETECTED',
        message: `Conflicto de concurrencia: La incidencia fue modificada previamente por ${registroActual.dispositivo_origen} (Versión actual en la nube: v${registroActual.version}).`,
        registroActual: registroActual,
        versionIntentada: Number(version)
      });
    }

    const incidenciaActualizada = updateResult.rows[0];
    await logAuditoria(req.user.email, req, `Actualización de incidencia: ${id} a versión v${incidenciaActualizada.version}`);

    // Difusión instantánea del cambio a los clientes móviles
    broadcastIncidencias('incidencia_actualizada', incidenciaActualizada);

    return res.json({
      message: 'Incidencia actualizada correctamente.',
      incidencia: incidenciaActualizada
    });
  } catch (err) {
    console.error('Error al actualizar incidencia en Neon:', err.message);
    return res.status(500).json({ message: 'Error al actualizar incidencia en la base de datos.' });
  }
});

// -------------------------------------------------------------
// 5. ELIMINACIÓN DE INCIDENCIA (Exclusivo Admin)
// -------------------------------------------------------------
router.delete('/api/incidencias/:id', authenticateUser, async (req, res) => {
  const isAdmin = req.user.role === 'admin' || req.user.email === adminEmail;
  if (!isAdmin) {
    return res.status(403).json({ message: 'Acceso denegado. Solo administradores pueden eliminar incidencias.' });
  }

  const { id } = req.params;

  try {
    const deleteResult = await pool.query('DELETE FROM incidencias WHERE id = $1 RETURNING id, titulo', [id]);
    if (deleteResult.rowCount === 0) {
      return res.status(404).json({ message: 'La incidencia no existe o ya fue eliminada.' });
    }

    await logAuditoria(req.user.email, req, `Eliminación de incidencia: ${id}`);
    broadcastIncidencias('incidencia_eliminada', { id });

    return res.json({
      message: 'Incidencia eliminada de Neon Cloud.',
      id: id
    });
  } catch (err) {
    console.error('Error al eliminar incidencia en Neon:', err.message);
    return res.status(500).json({ message: 'Error interno al eliminar incidencia.' });
  }
});

// -------------------------------------------------------------
// 6. SINCRONIZACIÓN POR LOTES (Cola offline local de SQLite)
// -------------------------------------------------------------
router.post('/api/incidencias/sync-batch', authenticateUser, async (req, res) => {
  const { pendientes } = req.body ?? {};
  if (!Array.isArray(pendientes) || pendientes.length === 0) {
    return res.status(400).json({ message: 'El lote de incidencias pendientes debe ser un arreglo no vacío.' });
  }

  const procesados = [];
  const errores = [];

  for (const item of pendientes) {
    try {
      const idFinal = item.id || `INC-${Date.now().toString().slice(-6)}-${Math.floor(100 + Math.random() * 900)}`;
      const result = await pool.query(`
        INSERT INTO incidencias (
          id, titulo, descripcion, prioridad, estado, asignado_a,
          dispositivo_origen, usuario_email, usuario_nombre, version, created_at, updated_at
        ) VALUES ($1, $2, $3, $4, 'Abierta', 'Sin Asignar', $5, $6, $7, 1, NOW(), NOW())
        ON CONFLICT (id) DO UPDATE SET
          titulo = EXCLUDED.titulo,
          descripcion = EXCLUDED.descripcion,
          prioridad = EXCLUDED.prioridad,
          updated_at = NOW()
        RETURNING *;
      `, [
        idFinal,
        String(item.titulo || 'Sin título').trim(),
        String(item.descripcion || 'Sin descripción').trim(),
        item.prioridad || 'Media',
        item.dispositivo_origen || 'Dispositivo Offline Sincronizado',
        req.user.email,
        req.user.nombre || req.user.email.split('@')[0]
      ]);

      const subido = result.rows[0];
      procesados.push(subido);
      broadcastIncidencias('incidencia_creada', subido);
    } catch (e) {
      errores.push({ item, error: e.message });
    }
  }

  return res.json({
    message: `Sincronización por lote completada: ${procesados.length} procesadas.`,
    procesados,
    errores
  });
});

module.exports = router;

