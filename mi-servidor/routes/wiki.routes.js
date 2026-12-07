const express = require('express');
const pool = require('../db');
const { dbState } = require('../config/server.config');

const router = express.Router();

// Endpoint para armaduras
router.get('/armaduras', async (req, res) => {
  try {
    if (!dbState.databaseAvailable) {
      return res.json([]);
    }
    const resultado = await pool.query('SELECT * FROM armaduras');
    res.json(resultado.rows);
  } catch (err) {
    console.error(err.message);
    res.status(500).send('Error en el servidor');
  }
});

// Endpoint para hechizos
router.get('/hechizos', async (req, res) => {
  try {
    if (!dbState.databaseAvailable) {
      return res.json([]);
    }
    const resultado = await pool.query('SELECT * FROM hechizos');
    res.json(resultado.rows);
  } catch (err) {
    console.error(err.message);
    res.status(500).send('Error en el servidor');
  }
});

// Endpoint para milagros
router.get('/milagros', async (req, res) => {
  try {
    if (!dbState.databaseAvailable) {
      return res.json([]);
    }
    const resultado = await pool.query('SELECT * FROM milagros');
    res.json(resultado.rows);
  } catch (err) {
    console.error(err.message);
    res.status(500).send('Error en el servidor');
  }
});

// Endpoint para clases
router.get('/clases', async (req, res) => {
  try {
    if (!dbState.databaseAvailable) {
      return res.json([]);
    }
    const resultado = await pool.query('SELECT * FROM clases ORDER BY id ASC');
    res.json(resultado.rows);
  } catch (err) {
    console.error(err.message);
    res.status(500).send('Error en el servidor');
  }
});

// Endpoint para talismanes
router.get('/talismanes', async (req, res) => {
  try {
    if (!dbState.databaseAvailable) {
      return res.json([]);
    }
    const resultado = await pool.query('SELECT * FROM talismanes');
    res.json(resultado.rows);
  } catch (err) {
    console.error(err.message);
    res.status(500).send('Error en el servidor');
  }
});

// Endpoint para personajes
router.get('/personajes', async (req, res) => {
  try {
    if (!dbState.databaseAvailable) {
      return res.json([]);
    }
    const resultado = await pool.query('SELECT * FROM personajes');
    res.json(resultado.rows);
  } catch (err) {
    console.error(err.message);
    res.status(500).send('Error en el servidor');
  }
});

// Endpoint para builds
router.get('/builds', async (req, res) => {
  try {
    if (!dbState.databaseAvailable) {
      return res.json([]);
    }
    const resultado = await pool.query('SELECT * FROM builds');
    res.json(resultado.rows);
  } catch (err) {
    console.error(err.message);
    res.status(500).send('Error en el servidor');
  }
});

module.exports = router;
