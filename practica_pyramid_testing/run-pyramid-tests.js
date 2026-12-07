/**
 * Suite Automatizada: Pirámide de Pruebas (Unitarias, Integración y E2E)
 * Conectada a Base de Datos Real en la Nube: Neon Serverless PostgreSQL (neondb)
 * Proyecto: Ecosistema Wiki Elden Ring (mi-servidor / telefono_app)
 * Alumno: Santiago Alberto Martínez Hernández (IDGS16)
 *
 * Ejecución: node practica_pyramid_testing/run-pyramid-tests.js
 */

const path = require('node:path');
const assert = require('node:assert/strict');

// Resolver dependencias desde mi-servidor/node_modules y cargar .env de mi-servidor (Neon DB)
module.paths.unshift(path.resolve(__dirname, '../mi-servidor/node_modules'));
require('dotenv').config({ path: path.resolve(__dirname, '../mi-servidor/.env') });

const express = require('express');
const bcrypt = require('bcryptjs');

// Módulos reales del proyecto (mi-servidor conectado a Neon PostgreSQL)
const { isValidEmail, isStrongPassword, buildSessionUser } = require('../mi-servidor/utils/validators');
const {
  createMfaChallenge,
  readMfaChallenge
} = require('../mi-servidor/services/in-memory-store.service');
const { dbState } = require('../mi-servidor/config/server.config');
const { initDatabase } = require('../mi-servidor/services/db-init.service');
const authRouter = require('../mi-servidor/routes/auth.routes');
const armasRouter = require('../mi-servidor/routes/armas.routes');
const pool = require('../mi-servidor/db');

const TEST_PORT = 3299;
const BASE_URL = `http://127.0.0.1:${TEST_PORT}`;

async function httpRequest(endpoint, options = {}) {
  const url = `${BASE_URL}${endpoint}`;
  const method = options.method || 'GET';
  const headers = { 'Content-Type': 'application/json', ...(options.headers || {}) };
  const body = options.body ? JSON.stringify(options.body) : undefined;

  const start = performance.now();
  const res = await fetch(url, { method, headers, body });
  const durationMs = (performance.now() - start).toFixed(2);

  const contentType = res.headers.get('content-type') || '';
  const data = contentType.includes('application/json') ? await res.json() : await res.text();
  return { status: res.status, data, durationMs };
}

async function runPyramidSuite() {
  console.log('================================================================================');
  console.log('  EJECUCIÓN DE PIRÁMIDE DE PRUEBAS (UNITARIAS, INTEGRACIÓN Y E2E)               ');
  console.log('  Proyecto: Ecosistema Wiki Elden Ring | Cloud DB: Neon PostgreSQL (neondb)     ');
  console.log('================================================================================\n');

  const results = [];

  async function recordTest(level, id, description, fn) {
    const start = performance.now();
    try {
      const detail = await fn();
      const duration = (performance.now() - start).toFixed(2);
      results.push({ level, id, description, status: 'PASS', duration: `${duration}ms`, detail });
      console.log(`[PASS] [${level}] ${id} - ${description} (${duration}ms)`);
      if (detail) console.log(`       ↳ Evidencia: ${detail}`);
    } catch (err) {
      const duration = (performance.now() - start).toFixed(2);
      results.push({ level, id, description, status: 'FAIL', duration: `${duration}ms`, detail: err.message });
      console.error(`[FAIL] [${level}] ${id} - ${description}: ${err.message}`);
    }
  }

  // ===========================================================================
  // FASE 2: PRUEBAS UNITARIAS (BASE DE LA PIRÁMIDE - AISLADAS DE NEON)
  // ===========================================================================
  console.log('--- FASE 2: PRUEBAS UNITARIAS (Lógica de Negocio y Dobles de Prueba) ---');

  // UT-01: Caso Válido
  await recordTest(
    'UNITARIA',
    'UT-01',
    'Caso válido: Validación de credenciales fuertes y sanitización de sesión (buildSessionUser)',
    async () => {
      assert.equal(isValidEmail('melina.grace@eldenring.org'), true);
      assert.equal(isStrongPassword('RanniMoon#2026'), true);

      const rawDbRow = {
        id: 42,
        nombre: 'Melina',
        email: 'melina.grace@eldenring.org',
        role: 'admin',
        password_hash: '$2b$10$secretHashValueShouldNotLeak',
        mfa_secret: 'JBSWY3DPEHPK3PXP',
        mfa_enabled: 1
      };
      const sessionUser = buildSessionUser(rawDbRow);
      assert.deepEqual(sessionUser, {
        id: 42,
        nombre: 'Melina',
        email: 'melina.grace@eldenring.org',
        role: 'admin',
        mfaEnabled: true
      });
      assert.equal('password_hash' in sessionUser, false);
      assert.equal('mfa_secret' in sessionUser, false);
      return 'isValidEmail=true, isStrongPassword=true, campos sensibles excluidos de sesión.';
    }
  );

  // UT-02: Caso Límite (Boundary Value + Test Double / Stub de Reloj)
  await recordTest(
    'UNITARIA',
    'UT-02',
    'Caso límite: Frontera exacta de 8 caracteres en clave y expiración MFA (Stub de Date.now)',
    async () => {
      assert.equal(isStrongPassword('Ab1!xyz'), false, '7 caracteres debe ser rechazado');
      assert.equal(isStrongPassword('Ab1!xyzw'), true, '8 caracteres exactos debe ser aceptado');

      const realDateNow = Date.now;
      const baseTime = 1700000000000;
      try {
        Date.now = () => baseTime;
        const token = createMfaChallenge(777);

        // Exactamente en el límite de 120,000 ms (2 minutos): vigente
        Date.now = () => baseTime + 120000;
        const validBoundary = readMfaChallenge(token);
        assert.notEqual(validBoundary, null, 'En t = +120,000ms exactos el desafío sigue vigente');

        // 1 milisegundo después del límite (120,001 ms): expira
        Date.now = () => baseTime + 120001;
        const expiredBoundary = readMfaChallenge(token);
        assert.equal(expiredBoundary, null, 'En t = +120,001ms el desafío debe expirar');
      } finally {
        Date.now = realDateNow;
      }
      return 'Frontera 7 vs 8 chars verificada; Stub Date.now validó t=+120000ms (activo) y t=+120001ms (expirado).';
    }
  );

  // UT-03: Caso Inválido o de Error
  await recordTest(
    'UNITARIA',
    'UT-03',
    'Caso inválido/error: Rechazo de entradas nulas, correos malformados y claves sin complejidad',
    async () => {
      assert.equal(isValidEmail(''), false);
      assert.equal(isValidEmail('usuario_sin_arroba.com'), false);
      assert.equal(isValidEmail('espacio en@correo.com'), false);
      assert.equal(isStrongPassword(null), false);
      assert.equal(isStrongPassword(undefined), false);
      assert.equal(isStrongPassword('solominusculas123!'), false);
      assert.equal(isStrongPassword('SOLOMAYUSCULAS123!'), false);
      assert.equal(isStrongPassword('SinNumerosNiNada!'), false);
      assert.equal(isStrongPassword('SinSimbolos12345'), false);
      assert.equal(readMfaChallenge('token_inexistente_000'), null);
      return '10 entradas inválidas/nulas rechazadas sin lanzar excepciones no controladas.';
    }
  );

  // ===========================================================================
  // CONEXIÓN REAL A NEON POSTGRESQL PARA FASES 3 (INTEGRACIÓN) Y 4 (E2E)
  // ===========================================================================
  console.log('\n--- CONECTANDO A NEON SERVERLESS POSTGRESQL (aws.neon.tech/neondb) ---');
  await initDatabase();
  assert.equal(dbState.databaseAvailable, true, 'La conexión a Neon PostgreSQL debe estar activa');

  const app = express();
  app.use(express.json());
  app.use('/auth', authRouter);
  app.use(armasRouter);

  const server = await new Promise((resolve) => {
    const s = app.listen(TEST_PORT, '127.0.0.1', () => resolve(s));
  });

  const testUserEmail = 'pyramid_blaidd_test@carian.org';
  const testAdminEmail = 'pyramid_admin_marika@aegis.com';
  const testWeaponName = 'Espadón de la Luna Negra (Pyramid E2E)';

  try {
    // Limpiar posibles datos previos de pruebas en Neon
    await pool.query('DELETE FROM usuarios WHERE email IN ($1, $2)', [testUserEmail, testAdminEmail]);
    await pool.query('DELETE FROM armas WHERE nombre = $1', [testWeaponName]);

    // =========================================================================
    // FASE 3: PRUEBAS DE INTEGRACIÓN REAL (EXPRESS + AUTH + BCRYPT + NEON DB)
    // =========================================================================
    console.log('\n--- FASE 3: PRUEBAS DE INTEGRACIÓN (Express + Controladores + Neon PostgreSQL) ---');

    // IT-01: Integración de flujo correcto (AuthController + Validators + Bcrypt + Tabla usuarios en Neon)
    await recordTest(
      'INTEGRACIÓN',
      'IT-01',
      'Flujo correcto: Registro HTTP persiste en tabla "usuarios" de Neon PostgreSQL con hash bcrypt',
      async () => {
        const payload = {
          nombre: 'Blaidd el Semilobo',
          email: testUserEmail,
          password: 'ShadowWolf#2026'
        };
        const res = await httpRequest('/auth/register', { method: 'POST', body: payload });
        assert.equal(res.status, 201);
        assert.equal(res.data.user.email, testUserEmail);
        assert.equal(res.data.user.role, 'user');

        // Consultar directamente en Neon PostgreSQL que la fila existe y su hash bcrypt es válido
        const dbRow = await pool.query('SELECT id, email, role, password_hash FROM usuarios WHERE email = $1', [testUserEmail]);
        assert.equal(dbRow.rowCount, 1);
        const hashMatches = await bcrypt.compare('ShadowWolf#2026', dbRow.rows[0].password_hash);
        assert.equal(hashMatches, true);
        return `HTTP ${res.status} (${res.durationMs}ms) -> Fila ID=${dbRow.rows[0].id} verificada en Neon PostgreSQL con hash bcrypt válido.`;
      }
    );

    // IT-02: Integración de manejo de errores reales (Restricción UNIQUE en Neon 409 + RBAC Middleware 403)
    await recordTest(
      'INTEGRACIÓN',
      'IT-02',
      'Manejo de errores: Duplicado en Neon PostgreSQL (409 Conflict) y bloqueo RBAC a rol user (403)',
      async () => {
        // 1. Intentar registrar el mismo correo en Neon PostgreSQL
        const dupRes = await httpRequest('/auth/register', {
          method: 'POST',
          body: {
            nombre: 'Clon de Blaidd',
            email: testUserEmail.toUpperCase(),
            password: 'ShadowWolf#2026'
          }
        });
        assert.equal(dupRes.status, 409);

        // 2. Iniciar sesión con Blaidd (rol 'user') contra Neon y tratar de crear un arma en POST /armas
        const loginRes = await httpRequest('/auth/login', {
          method: 'POST',
          body: { email: testUserEmail, password: 'ShadowWolf#2026' }
        });
        assert.equal(loginRes.status, 200);
        const userJwt = loginRes.data.token;

        const forbiddenRes = await httpRequest('/armas', {
          method: 'POST',
          headers: { Authorization: `Bearer ${userJwt}` },
          body: { nombre: 'Espada Prohibida', rareza: 4, peso: 10 }
        });
        assert.equal(forbiddenRes.status, 403);
        return `Neon rechazó duplicado con HTTP ${dupRes.status}; Middleware RBAC bloqueó rol 'user' con HTTP ${forbiddenRes.status}.`;
      }
    );

    // =========================================================================
    // FASE 4: PRUEBA END-TO-END AUTOMATIZADA CONTRA NEON POSTGRESQL
    // =========================================================================
    console.log('\n--- FASE 4: PRUEBA E2E AUTOMATIZADA (Flujo Completo en Neon PostgreSQL) ---');

    await recordTest(
      'E2E',
      'E2E-01',
      'Flujo completo en Neon: Registro -> Elevación Admin -> Login JWT -> Alta Arma -> Consulta Catálogo + Eliminación',
      async () => {
        // Paso 1: Registrar usuario en Neon PostgreSQL y asignarle rol 'admin' en la BD real
        const regRes = await httpRequest('/auth/register', {
          method: 'POST',
          body: {
            nombre: 'Reina Marika (Admin E2E)',
            email: testAdminEmail,
            password: 'GoldenOrder#2026'
          }
        });
        assert.equal(regRes.status, 201);
        await pool.query("UPDATE usuarios SET role = 'admin' WHERE email = $1", [testAdminEmail]);

        // Paso 2: Iniciar sesión contra Neon PostgreSQL para recibir JWT con role='admin'
        const loginAdmin = await httpRequest('/auth/login', {
          method: 'POST',
          body: {
            email: testAdminEmail,
            password: 'GoldenOrder#2026'
          }
        });
        assert.equal(loginAdmin.status, 200);
        assert.equal(loginAdmin.data.user.role, 'admin');
        const adminJwt = loginAdmin.data.token;

        // Paso 3: Crear nueva arma en la tabla 'armas' de Neon PostgreSQL usando el JWT
        const createWeapon = await httpRequest('/armas', {
          method: 'POST',
          headers: { Authorization: `Bearer ${adminJwt}` },
          body: {
            nombre: testWeaponName,
            rareza: 5,
            peso: 10.0,
            escalado: 'Int B, Fue D',
            descripcion: 'Espadón insertado en Neon PostgreSQL durante prueba E2E.'
          }
        });
        assert.equal(createWeapon.status, 201);
        const createdWeaponId = createWeapon.data.id;

        // Paso 4: Consultar catálogo público (GET /armas) desde Neon y verificar dano_base calculado (155)
        const catalogRes = await httpRequest('/armas', { method: 'GET' });
        assert.equal(catalogRes.status, 200);
        const found = catalogRes.data.find((w) => Number(w.id) === Number(createdWeaponId));
        assert.ok(found, 'El arma recién creada en Neon debe aparecer en GET /armas');
        assert.equal(found.dano_base, 155);

        return `Flujo E2E en Neon exitoso: Usuario Admin creado -> JWT emitido -> Arma ID=${createdWeaponId} persistida en Neon -> GET /armas verificó dano_base=${found.dano_base}.`;
      }
    );
  } finally {
    // Limpiar datos de prueba en Neon para mantener la BD limpia
    await pool.query('DELETE FROM armas WHERE nombre = $1', [testWeaponName]);
    await pool.query('DELETE FROM usuarios WHERE email IN ($1, $2)', [testUserEmail, testAdminEmail]);
    await new Promise((resolve) => server.close(resolve));
    await pool.end();
  }

  // ===========================================================================
  // RESUMEN FINAL DE LA PIRÁMIDE EJECUTADA
  // ===========================================================================
  console.log('\n================================================================================');
  console.log('  RESUMEN DE EJECUCIÓN - SUITE PIRÁMIDE DE PRUEBAS (NEON POSTGRESQL)            ');
  console.log('================================================================================');
  console.table(results.map(({ level, id, status, duration, description }) => ({
    Nivel: level,
    ID: id,
    Estado: status,
    Tiempo: duration,
    Caso: description.slice(0, 62)
  })));

  const failed = results.filter((r) => r.status !== 'PASS');
  if (failed.length > 0) {
    process.exit(1);
  } else {
    console.log('\n✅ TODAS LAS PRUEBAS DE LA PIRÁMIDE (CONECTADAS A NEON POSTGRESQL) PASARON EXITOSAMENTE.');
    process.exit(0);
  }
}

runPyramidSuite();
