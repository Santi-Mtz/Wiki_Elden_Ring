const jwt = require('jsonwebtoken');
const pool = require('../db');
const { jwtSecret } = require('../config/server.config');

function hasAdminAccess(req) {
  const authHeader = req.headers['authorization'];
  const token = authHeader && authHeader.split(' ')[1];
  
  if (!token) {
    return false;
  }

  try {
    const decoded = jwt.verify(token, jwtSecret);
    return decoded.role === 'admin';
  } catch (err) {
    console.error('Error al validar token de admin:', err.message);
    return false;
  }
}

function ensureAdmin(req, res) {
  if (hasAdminAccess(req)) {
    return true;
  }

  res.status(403).json({ message: 'Acceso solo para administradores.' });
  return false;
}

async function logAuditoria(usuario, req, accion) {
  try {
    const ip = req ? (req.headers['x-forwarded-for'] || req.socket.remoteAddress || '127.0.0.1') : '127.0.0.1';
    const cleanIp = ip.replace(/^.*ffff:/, '').replace(/^.*:/, '');
    await pool.query(
      'INSERT INTO bitacora (usuario, ip_address, accion) VALUES ($1, $2, $3)',
      [usuario || 'Anónimo', cleanIp, accion]
    );
    console.log(`[AUDIT] User: ${usuario || 'Anónimo'} | IP: ${cleanIp} | Action: ${accion}`);
  } catch (err) {
    console.error('Error al registrar auditoría:', err.message);
  }
}

module.exports = {
  hasAdminAccess,
  ensureAdmin,
  logAuditoria
};
