const express = require('express');
const http = require('node:http');
const jwt = require('jsonwebtoken');
require('dotenv').config();

const authRouter = require('../routes/auth.routes');
const armasRouter = require('../routes/armas.routes');
const syncRouter = require('../routes/sync.routes');
const incidenciasRouter = require('../routes/incidencias.routes');
const { jwtSecret, adminEmail, dbState } = require('../config/server.config');
const { initDatabase } = require('../services/db-init.service');
const pool = require('../db');

const TEST_PORT = 3288;
const BASE_URL = `http://127.0.0.1:${TEST_PORT}`;

const app = express();
app.use(express.json());
app.use('/auth', authRouter);
app.use(armasRouter);
app.use(syncRouter);
app.use(incidenciasRouter);

let server;

const adminToken = jwt.sign(
  { id: 9999, email: adminEmail, role: 'admin', nombre: 'Admin CI' },
  jwtSecret,
  { expiresIn: '1h' }
);

function request(path, options = {}) {
  const url = `${BASE_URL}${path}`;
  const method = options.method || 'GET';
  const headers = { 'Content-Type': 'application/json', ...(options.headers || {}) };
  const body = options.body ? JSON.stringify(options.body) : undefined;
  return fetch(url, { method, headers, body });
}

async function runCiPipelineSuite() {
  console.log('========================================================================');
  console.log(' CI/CD PIPELINE - EJECUCIÓN AUTOMATIZADA DE PRUEBAS DE INTEGRACIÓN');
  console.log(' Proyecto: Ecosistema Móvil Wiki Elden Ring (mi-servidor / Neon Cloud)');
  console.log('========================================================================\n');

  const startTime = Date.now();
  let passedCount = 0;
  let failedCount = 0;

  async function testCase(id, description, fn) {
    try {
      process.stdout.write(`[EJECUTANDO] ${id}: ${description}... `);
      await fn();
      console.log('APROBADO');
      passedCount++;
    } catch (err) {
      console.log(`FALLIDO (${err.message})`);
      failedCount++;
    }
  }

  try {
    // 1. Integración de Endpoint de Catálogo
    await testCase('CI-01', 'Consumo HTTP de catálogo de armas (/armas y /api/armas/resumen)', async () => {
      const res = await request('/armas');
      if (res.status !== 200) throw new Error(`Status ${res.status}`);
      const data = await res.json();
      const items = Array.isArray(data) ? data : data.data;
      if (!items || items.length === 0) throw new Error('Catálogo vacío');
      if (items[0].dano_base === undefined) throw new Error('Falta dano_base calculado');
    });

    // 2. Integración de Seguridad y Bloqueo Perimetral
    await testCase('CI-02', 'Seguridad perimetral HTTP - Rechazo de acceso sin token (401)', async () => {
      const res = await request('/api/incidencias');
      if (res.status !== 401) throw new Error(`Esperaba 401, obtuve: ${res.status}`);
    });

    // 3. Integración de Acceso Autorizado con Token
    await testCase('CI-03', 'Acceso autorizado con Bearer Token JWT administrativo (200 OK)', async () => {
      const res = await request('/api/incidencias', {
        headers: { Authorization: `Bearer ${adminToken}` },
      });
      if (res.status !== 200) throw new Error(`Esperaba 200, obtuve: ${res.status}`);
      const data = await res.json();
      if (!Array.isArray(data.incidencias)) throw new Error('Respuesta debe contener array de incidencias');
    });

    // 4. Integración de Validación de Payload (400 Bad Request)
    await testCase('CI-04', 'Validación de payload en mutaciones (Rechazo 400 ante título vacío)', async () => {
      const res = await request('/api/incidencias', {
        method: 'POST',
        headers: { Authorization: `Bearer ${adminToken}` },
        body: { prioridad: 'Alta' }, // Falta titulo y descripcion
      });
      if (res.status !== 400) throw new Error(`Esperaba 400 Bad Request, obtuve: ${res.status}`);
    });

    // 5. Integración de Persistencia y Control de Concurrencia (OCC)
    await testCase('CI-05', 'Persistencia y verificación de versiones OCC en base de datos', async () => {
      // Inserción de prueba
      const insertRes = await request('/api/incidencias', {
        method: 'POST',
        headers: { Authorization: `Bearer ${adminToken}` },
        body: {
          titulo: 'Incidencia CI OCC',
          descripcion: 'Prueba automatizada de pipeline',
          prioridad: 'Media',
        },
      });
      if (insertRes.status !== 201) throw new Error(`Inserción falló con status ${insertRes.status}`);
      const insertData = await insertRes.json();
      const createdId = insertData.data ? insertData.data.id : insertData.incidencia.id;
      if (!createdId) throw new Error('No se retornó el ID de la incidencia');

      // Actualización legítima con version = 1
      const updateRes = await request(`/api/incidencias/${createdId}`, {
        method: 'PUT',
        headers: { Authorization: `Bearer ${adminToken}` },
        body: { estado: 'En Proceso', version: 1 },
      });
      if (updateRes.status !== 200) throw new Error(`Actualización legítima falló: ${updateRes.status}`);

      // Actualización en conflicto con versión desfasada (version = 1 cuando ahora es 2)
      const conflictRes = await request(`/api/incidencias/${createdId}`, {
        method: 'PUT',
        headers: { Authorization: `Bearer ${adminToken}` },
        body: { estado: 'Resuelta', version: 1 },
      });
      if (conflictRes.status !== 409) throw new Error(`Esperaba 409 Conflict, obtuve: ${conflictRes.status}`);

      // Limpieza segura
      await request(`/api/incidencias/${createdId}`, {
        method: 'DELETE',
        headers: { Authorization: `Bearer ${adminToken}` },
      });
    });

  } catch (err) {
    console.error('Error general en la suite:', err.message);
  } finally {
    if (server) server.close();
    try {
      await pool.end();
    } catch (_) {}

    const duration = ((Date.now() - startTime) / 1000).toFixed(2);
    console.log('\n========================================================================');
    console.log(` RESUMEN CI: ${passedCount} APROBADAS | ${failedCount} FALLIDAS | Tiempo: ${duration}s`);
    console.log('========================================================================\n');

    process.exit(failedCount > 0 ? 1 : 0);
  }
}

// Inicializar base de datos y arrancar servidor de prueba
(async () => {
  try {
    await initDatabase();
  } catch (e) {
    console.warn('Iniciando con fallback para pruebas CI...');
    dbState.databaseAvailable = true;
  }
  server = app.listen(TEST_PORT, '127.0.0.1', () => {
    runCiPipelineSuite();
  });
})();
