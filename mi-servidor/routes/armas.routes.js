const express = require('express');
const pool = require('../db');
const { dbState } = require('../config/server.config');
const { ensureAdmin } = require('../middlewares/auth.middleware');
const { broadcastWikiUpdate } = require('../services/wiki-watcher.service');

const router = express.Router();

// Ruta para ver todas las armas del Catálogo
router.get('/armas', async (req, res) => {
  try {
    if (!dbState.databaseAvailable) {
      return res.json([]);
    }

    const resultado = await pool.query(
      'SELECT a.*, t.nombre AS tipo FROM armas a LEFT JOIN tipos_arma t ON a.tipo_id = t.id ORDER BY a.id ASC'
    );
    const rowsWithDamage = resultado.rows.map(row => {
      const rareza = Number(row.rareza || 1);
      const peso = Number(row.peso || 0);
      const calculatedDano = 80 + (rareza * 10) + Math.round(peso * 2.5);
      return {
        ...row,
        dano_base: calculatedDano
      };
    });

    res.json(rowsWithDamage);
  } catch (err) {
    console.error(err.message);
    res.status(500).send('Error en el servidor');
  }
});

// Práctica 12: Endpoint Optimizado para Móvil (Payload ligero y proyecciones limpias)
router.get('/api/armas/resumen', async (req, res) => {
  try {
    if (!dbState.databaseAvailable) {
      return res.json([]);
    }

    const resultado = await pool.query(`
      SELECT a.id, a.nombre, a.rareza, a.peso, t.nombre AS tipo
      FROM armas a
      LEFT JOIN tipos_arma t ON a.tipo_id = t.id
      ORDER BY a.id ASC
    `);

    const summary = resultado.rows.map(row => {
      const rareza = Number(row.rareza || 1);
      const peso = Number(row.peso || 0);
      return {
        id: row.id,
        nombre: row.nombre,
        tipo: row.tipo,
        rareza,
        peso,
        dano_base: 80 + (rareza * 10) + Math.round(peso * 2.5)
      };
    });

    res.json(summary);
  } catch (err) {
    console.error('Error en /api/armas/resumen:', err.message);
    res.status(500).send('Error en el servidor');
  }
});

// Tipos de arma
router.get('/tipos-arma', async (req, res) => {
  try {
    if (!dbState.databaseAvailable) {
      return res.json([]);
    }

    const resultado = await pool.query('SELECT id, nombre FROM tipos_arma ORDER BY nombre ASC');
    res.json(resultado.rows);
  } catch (err) {
    console.error(err.message);
    res.status(500).send('Error en el servidor');
  }
});

// Crear arma (Admin)
router.post('/armas', async (req, res) => {
  if (!ensureAdmin(req, res)) {
    return;
  }

  if (!dbState.databaseAvailable) {
    return res.status(503).json({ message: 'Base de datos no disponible.' });
  }

  const { nombre, tipo_id, rareza, peso, escalado, descripcion } = req.body ?? {};
  const safeName = String(nombre || '').trim();
  if (!safeName) {
    return res.status(400).json({ message: 'El nombre es obligatorio.' });
  }

  const safeRareza = Number.isFinite(Number(rareza)) ? Number(rareza) : 1;
  const safePeso = Number.isFinite(Number(peso)) ? Number(peso) : 0;
  const safeTipoId = Number.isFinite(Number(tipo_id)) ? Number(tipo_id) : null;

  try {
    const insert = await pool.query(
      `
        INSERT INTO armas (nombre, tipo_id, rareza, peso, escalado, descripcion)
        VALUES ($1, $2, $3, $4, $5, $6)
        RETURNING *
      `,
      [
        safeName,
        safeTipoId,
        Math.min(Math.max(safeRareza, 1), 5),
        Math.max(safePeso, 0),
        String(escalado || '').trim() || null,
        String(descripcion || '').trim() || null
      ]
    );

    broadcastWikiUpdate({ table: 'armas' });
    return res.status(201).json(insert.rows[0]);
  } catch (err) {
    console.error('Error al crear arma:', err.message);
    if (err.code === '23505') {
      return res.status(409).json({ message: `El arma "${safeName}" ya existe.` });
    }
    return res.status(500).json({ message: 'No se pudo crear el arma: ' + err.message });
  }
});

// Actualizar arma (Admin)
router.put('/armas/:id', async (req, res) => {
  if (!ensureAdmin(req, res)) {
    return;
  }

  const id = Number(req.params.id);
  if (!Number.isFinite(id) || id <= 0) {
    return res.status(400).json({ message: 'ID invalido.' });
  }

  if (!dbState.databaseAvailable) {
    return res.status(503).json({ message: 'Base de datos no disponible.' });
  }

  const { nombre, tipo_id, rareza, peso, escalado, descripcion } = req.body ?? {};
  const safeName = String(nombre || '').trim();
  if (!safeName) {
    return res.status(400).json({ message: 'El nombre es obligatorio.' });
  }

  const safeRareza = Number.isFinite(Number(rareza)) ? Number(rareza) : 1;
  const safePeso = Number.isFinite(Number(peso)) ? Number(peso) : 0;
  const safeTipoId = Number.isFinite(Number(tipo_id)) ? Number(tipo_id) : null;

  try {
    const update = await pool.query(
      `
        UPDATE armas
        SET
          nombre = $1,
          tipo_id = $2,
          rareza = $3,
          peso = $4,
          escalado = $5,
          descripcion = $6,
          updated_at = NOW()
        WHERE id = $7
        RETURNING *
      `,
      [
        safeName,
        safeTipoId,
        Math.min(Math.max(safeRareza, 1), 5),
        Math.max(safePeso, 0),
        String(escalado || '').trim() || null,
        String(descripcion || '').trim() || null,
        id
      ]
    );

    if (update.rowCount === 0) {
      return res.status(404).json({ message: 'Arma no encontrada.' });
    }

    broadcastWikiUpdate({ table: 'armas' });
    return res.json(update.rows[0]);
  } catch (err) {
    console.error('Error al actualizar arma:', err.message);
    if (err.code === '23505') {
      return res.status(409).json({ message: `El arma "${safeName}" ya existe.` });
    }
    return res.status(500).json({ message: 'No se pudo actualizar el arma: ' + err.message });
  }
});

// Eliminar arma (Admin)
router.delete('/armas/:id', async (req, res) => {
  if (!ensureAdmin(req, res)) {
    return;
  }

  const id = Number(req.params.id);
  if (!Number.isFinite(id) || id <= 0) {
    return res.status(400).json({ message: 'ID invalido.' });
  }

  if (!dbState.databaseAvailable) {
    return res.status(503).json({ message: 'Base de datos no disponible.' });
  }

  try {
    const deleted = await pool.query('DELETE FROM armas WHERE id = $1 RETURNING id', [id]);
    if (deleted.rowCount === 0) {
      return res.status(404).json({ message: 'Arma no encontrada.' });
    }

    broadcastWikiUpdate({ table: 'armas' });
    return res.json({ message: 'Arma eliminada.' });
  } catch (err) {
    console.error('Error al eliminar arma:', err.message);
    return res.status(500).json({ message: 'No se pudo eliminar el arma: ' + err.message });
  }
});

module.exports = router;
