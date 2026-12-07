const express = require('express');
const jwt = require('jsonwebtoken');
const { jwtSecret } = require('../config/server.config');
const { wikiSseClients } = require('../services/wiki-watcher.service');

const router = express.Router();

let sseClients = [];

// SSE para eventos de actualización de la Wiki en vivo
router.get('/events/wiki', (req, res) => {
  res.setHeader('Content-Type', 'text/event-stream');
  res.setHeader('Cache-Control', 'no-cache');
  res.setHeader('Connection', 'keep-alive');
  res.flushHeaders();

  wikiSseClients.add(res);
  res.write(`data: ${JSON.stringify({ type: 'connected', timestamp: new Date().toISOString() })}\n\n`);

  req.on('close', () => {
    wikiSseClients.delete(res);
  });
});

// SSE para suscripción de la Smart TV PWA
router.get('/sync/subscribe', (req, res) => {
  res.setHeader('Content-Type', 'text/event-stream');
  res.setHeader('Cache-Control', 'no-cache');
  res.setHeader('Connection', 'keep-alive');
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.flushHeaders();

  sseClients.push(res);

  req.on('close', () => {
    sseClients = sseClients.filter(client => client !== res);
  });
});

// Publicación de eventos hacia la Smart TV (cambio de vista, proyección de armas)
router.post('/sync/publish', (req, res) => {
  const authHeader = req.headers['authorization'];
  const token = authHeader && authHeader.split(' ')[1];
  if (!token) {
    return res.status(401).json({ message: 'No autorizado. Token no proporcionado.' });
  }
  try {
    jwt.verify(token, jwtSecret);
  } catch (err) {
    return res.status(403).json({ message: 'Token inválido o expirado.' });
  }

  const { event, data } = req.body ?? {};
  if (!event) {
    return res.status(400).json({ message: 'El nombre del evento es obligatorio.' });
  }

  sseClients.forEach(client => {
    try {
      client.write(`data: ${JSON.stringify({ event, data })}\n\n`);
    } catch (e) {
      console.error('Error al notificar cliente SSE:', e.message);
    }
  });

  return res.json({ message: 'Evento publicado correctamente.' });
});

module.exports = router;
