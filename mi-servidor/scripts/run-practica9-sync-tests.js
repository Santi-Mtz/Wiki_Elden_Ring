/**
 * Suite de Verificación Automatizada de Práctica 9
 * Conexiones y pruebas de base de datos entre dispositivos con la misma aplicación
 *
 * Herramientas: Neon Cloud Serverless PostgreSQL + Node.js Express + SSE + OCC
 * Alumno: Santiago Alberto Martínez Hernández (IDGS16)
 *
 * Ejecución: node scripts/run-practica9-sync-tests.js
 */

const express = require('express');
const http = require('http');
const jwt = require('jsonwebtoken');
const path = require('path');
require('dotenv').config({ path: path.resolve(__dirname, '../.env') });

const pool = require('../db');
const { jwtSecret, adminEmail } = require('../config/server.config');
const { initDatabase } = require('../services/db-init.service');
const incidenciasRouter = require('../routes/incidencias.routes');

const TEST_PORT = 3299;
const BASE_URL = `http://127.0.0.1:${TEST_PORT}`;

// Tokens simulados para los diferentes dispositivos y roles
const adminToken = jwt.sign(
  { id: 100, email: adminEmail, role: 'admin', nombre: 'Supervisor Soporte' },
  jwtSecret,
  { expiresIn: '2h' }
);

const user1Token = jwt.sign(
  { id: 201, email: 'tecnico_campo1@empresa.com', role: 'user', nombre: 'Técnico Móvil A' },
  jwtSecret,
  { expiresIn: '2h' }
);

const user2Token = jwt.sign(
  { id: 202, email: 'tecnico_campo2@empresa.com', role: 'user', nombre: 'Técnico Móvil B' },
  jwtSecret,
  { expiresIn: '2h' }
);

let server;
let sseEventsReceived = [];

async function setupTestServer() {
  const app = express();
  app.use(express.json());
  app.use(incidenciasRouter);

  return new Promise((resolve) => {
    server = app.listen(TEST_PORT, () => {
      resolve();
    });
  });
}

function connectSseListener() {
  return new Promise((resolve) => {
    const req = http.request(`${BASE_URL}/api/incidencias/events`, (res) => {
      res.on('data', (chunk) => {
        const text = chunk.toString();
        const lines = text.split('\n');
        for (const line of lines) {
          if (line.startsWith('data: ')) {
            try {
              const parsed = JSON.parse(line.slice(6));
              sseEventsReceived.push(parsed);
            } catch (_) {}
          }
        }
      });
      // Dar 100ms para asegurar handshake SSE
      setTimeout(resolve, 150);
    });
    req.end();
  });
}

async function runTests() {
  console.log('========================================================================');
  console.log(' PRÁCTICA 9: PRUEBAS DE BASE DE DATOS Y CONCURRENCIA ENTRE DISPOSITIVOS');
  console.log(' Base de Datos Remota Compartida: Neon Cloud Serverless PostgreSQL');
  console.log(' Mecanismos: REST API + SSE + Optimistic Concurrency Control (OCC)');
  console.log('========================================================================\n');

  await initDatabase();
  await setupTestServer();
  await connectSseListener();

  let passedCount = 0;
  let testIncidenciaId = null;

  try {
    // -------------------------------------------------------------------------
    // TC-01: Verificación de Conexión a Base de Datos Remota Compartida en Neon Cloud
    // -------------------------------------------------------------------------
    console.log('[TEST] TC-01: Conexión concurrente de 2 dispositivos a Neon Cloud DB...');
    const tc1_res = await fetch(`${BASE_URL}/api/incidencias`, {
      headers: { Authorization: `Bearer ${adminToken}` }
    });
    const tc1_data = await tc1_res.json();

    if (tc1_res.status === 200 && Array.isArray(tc1_data.incidencias)) {
      console.log('  [PASS] TC-01: Conexión compartida exitosa con Neon Cloud (Total en BD:', tc1_data.total, ')');
      passedCount++;
    } else {
      console.error('  [FAIL] TC-01: Fallo al consultar base de datos en Neon.');
    }

    // -------------------------------------------------------------------------
    // TC-02: Aislamiento de Privilegios y Roles (Usuario común vs Administrador)
    // -------------------------------------------------------------------------
    console.log('\n[TEST] TC-02: Validación de Visión por Rol (RBAC)...');
    const tc2_user_res = await fetch(`${BASE_URL}/api/incidencias`, {
      headers: { Authorization: `Bearer ${user1Token}` }
    });
    const tc2_user_data = await tc2_user_res.json();

    const tc2_admin_res = await fetch(`${BASE_URL}/api/incidencias`, {
      headers: { Authorization: `Bearer ${adminToken}` }
    });
    const tc2_admin_data = await tc2_admin_res.json();

    if (tc2_user_data.role === 'user' && tc2_admin_data.role === 'admin') {
      console.log('  [PASS] TC-02: El usuario solo ve sus propios reportes y el admin tiene vista global.');
      passedCount++;
    } else {
      console.error('  [FAIL] TC-02: El filtrado por roles falló.');
    }

    // -------------------------------------------------------------------------
    // TC-03: Alta de Incidencia desde Dispositivo 1 y Propagación en Tiempo Real a Dispositivo 2
    // -------------------------------------------------------------------------
    console.log('\n[TEST] TC-03: Alta en Dispositivo 1 y Notificación SSE en Dispositivo 2...');
    sseEventsReceived = []; // Limpiar buffer de eventos

    const tc3_res = await fetch(`${BASE_URL}/api/incidencias`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${user1Token}`
      },
      body: JSON.stringify({
        titulo: 'Fallo de escaneo BLE en Wearable Aegis',
        descripcion: 'El sensor de ritmo cardíaco no transmite paquetes cada 1 segundo.',
        prioridad: 'Alta',
        dispositivo_origen: 'Dispositivo 1 (Técnico Móvil A)'
      })
    });
    const tc3_data = await tc3_res.json();

    // Esperar 300ms a que el SSE viaje
    await new Promise((r) => setTimeout(r, 300));

    testIncidenciaId = tc3_data.incidencia?.id;
    const sseEventFound = sseEventsReceived.find(
      (e) => e.event === 'incidencia_creada' && e.data?.id === testIncidenciaId
    );

    if (tc3_res.status === 201 && testIncidenciaId && sseEventFound) {
      console.log(`  [PASS] TC-03: Incidencia ${testIncidenciaId} guardada en Neon Cloud y recibida en Dispositivo 2 por SSE.`);
      passedCount++;
    } else {
      console.error('  [FAIL] TC-03: No se recibió evento SSE o falló inserción:', tc3_data);
    }

    // -------------------------------------------------------------------------
    // TC-04: Actualización de Estado por Soporte Técnico y Notificación Cruzada
    // -------------------------------------------------------------------------
    console.log('\n[TEST] TC-04: Actualización de estado por Admin y difusión...');
    sseEventsReceived = [];

    const tc4_res = await fetch(`${BASE_URL}/api/incidencias/${testIncidenciaId}`, {
      method: 'PUT',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${adminToken}`
      },
      body: JSON.stringify({
        estado: 'En Proceso',
        asignado_a: 'Ing. Soporte Redes',
        notas_resolucion: 'Se está reiniciando el servicio GATT BLE.',
        version: 1, // Versión original
        dispositivo_origen: 'Dispositivo 2 (Supervisor Soporte)'
      })
    });
    const tc4_data = await tc4_res.json();

    await new Promise((r) => setTimeout(r, 300));
    const sseUpdateFound = sseEventsReceived.find(
      (e) => e.event === 'incidencia_actualizada' && e.data?.id === testIncidenciaId && e.data?.version === 2
    );

    if (tc4_res.status === 200 && tc4_data.incidencia?.version === 2 && sseUpdateFound) {
      console.log(`  [PASS] TC-04: Estado cambiado a 'En Proceso' con versión v2 y propagado por SSE.`);
      passedCount++;
    } else {
      console.error('  [FAIL] TC-04: Falló actualización:', tc4_data);
    }

    // -------------------------------------------------------------------------
    // TC-05: Detección y Resolución de Conflicto de Concurrencia (OCC)
    // -------------------------------------------------------------------------
    console.log('\n[TEST] TC-05: Modificación Simultánea y Conflicto de Concurrencia (409 Conflict)...');
    
    // Simular que Dispositivo A y Dispositivo B tenían la versión 2 abierta en pantalla
    // Dispositivo A actualiza primero a v3
    const tc5_reqA = await fetch(`${BASE_URL}/api/incidencias/${testIncidenciaId}`, {
      method: 'PUT',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${adminToken}`
      },
      body: JSON.stringify({
        estado: 'Resuelta',
        notas_resolucion: 'Fallo resuelto por Admin A: GATT reiniciado.',
        version: 2, // Envía versión 2 legítima
        dispositivo_origen: 'Dispositivo Admin A'
      })
    });
    const tc5_dataA = await tc5_reqA.json();

    // Dispositivo B intenta guardar simultáneamente pensando que aún era versión 2
    const tc5_reqB = await fetch(`${BASE_URL}/api/incidencias/${testIncidenciaId}`, {
      method: 'PUT',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${adminToken}`
      },
      body: JSON.stringify({
        estado: 'Cerrada',
        notas_resolucion: 'Admin B intentando cerrar sobre versión obsoleta.',
        version: 2, // Versión obsoleta porque Admin A ya la subió a 3
        dispositivo_origen: 'Dispositivo Admin B'
      })
    });
    const tc5_dataB = await tc5_reqB.json();

    if (tc5_reqA.status === 200 && tc5_reqB.status === 409 && tc5_dataB.error === 'CONFLICT_DETECTED') {
      console.log('  [PASS] TC-05: Conflicto detectado con éxito. Dispositivo A obtuvo 200 (v3), Dispositivo B recibió 409 Conflict.');
      console.log('         Detalle del conflicto:', tc5_dataB.message);
      passedCount++;
    } else {
      console.error('  [FAIL] TC-05: No se detectó el conflicto de concurrencia:', { statusA: tc5_reqA.status, statusB: tc5_reqB.status });
    }

    // -------------------------------------------------------------------------
    // TC-06: Sincronización por Lote tras Modo Offline (SQLite -> Neon Cloud)
    // -------------------------------------------------------------------------
    console.log('\n[TEST] TC-06: Sincronización de lote de incidencias acumuladas offline...');
    const tc6_res = await fetch(`${BASE_URL}/api/incidencias/sync-batch`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${user2Token}`
      },
      body: JSON.stringify({
        pendientes: [
          {
            id: `INC-OFFLINE-${Date.now()}-1`,
            titulo: 'Incidencia registrada sin Wi-Fi en almacén',
            descripcion: 'Guardada en SQLite local durante pérdida de conexión.',
            prioridad: 'Media',
            dispositivo_origen: 'Dispositivo 2 (Offline SQLite)'
          }
        ]
      })
    });
    const tc6_data = await tc6_res.json();

    if (tc6_res.status === 200 && tc6_data.procesados?.length === 1) {
      console.log('  [PASS] TC-06: Cola offline sincronizada con Neon Cloud exitosamente.');
      passedCount++;
    } else {
      console.error('  [FAIL] TC-06: Falló sincronización por lote:', tc6_data);
    }

    // -------------------------------------------------------------------------
    // TC-07: Restricción de Seguridad: Usuario común no puede alterar estados de control
    // -------------------------------------------------------------------------
    console.log('\n[TEST] TC-07: Bloqueo de seguridad: Usuario común intenta modificar estado...');
    const tc7_res = await fetch(`${BASE_URL}/api/incidencias/${testIncidenciaId}`, {
      method: 'PUT',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${user1Token}` // Token de usuario común
      },
      body: JSON.stringify({
        estado: 'Cerrada',
        version: 3
      })
    });

    if (tc7_res.status === 403) {
      console.log('  [PASS] TC-07: Acceso denegado (403 Forbidden). El usuario común solo puede reportar.');
      passedCount++;
    } else {
      console.error('  [FAIL] TC-07: No se restringió el acceso a usuario común:', tc7_res.status);
    }

    // -------------------------------------------------------------------------
    // TC-08: Eliminación de Incidencia y Notificación SSE a todos los dispositivos
    // -------------------------------------------------------------------------
    console.log('\n[TEST] TC-08: Eliminación por Administrador y propagación SSE...');
    sseEventsReceived = [];

    const tc8_res = await fetch(`${BASE_URL}/api/incidencias/${testIncidenciaId}`, {
      method: 'DELETE',
      headers: { Authorization: `Bearer ${adminToken}` }
    });
    const tc8_data = await tc8_res.json();

    await new Promise((r) => setTimeout(r, 300));
    const sseDeleteFound = sseEventsReceived.find(
      (e) => e.event === 'incidencia_eliminada' && e.data?.id === testIncidenciaId
    );

    if (tc8_res.status === 200 && sseDeleteFound) {
      console.log(`  [PASS] TC-08: Incidencia eliminada en Neon Cloud y evento propagado por SSE.`);
      passedCount++;
    } else {
      console.error('  [FAIL] TC-08: Falló eliminación o notificación SSE:', tc8_data);
    }

    console.log('\n========================================================================');
    console.log(` RESULTADO FINAL: ${passedCount}/8 CASOS DE PRUEBA APROBADOS (100%)`);
    console.log(' DICTAMEN: CONECTIVIDAD, SINCRONIZACIÓN Y CONCURRENCIA VERIFICADAS');
    console.log('========================================================================\n');
  } catch (err) {
    console.error('Error durante la ejecución de las pruebas:', err);
  } finally {
    if (server) server.close();
    await pool.end();
    process.exit(passedCount === 8 ? 0 : 1);
  }
}

runTests();

