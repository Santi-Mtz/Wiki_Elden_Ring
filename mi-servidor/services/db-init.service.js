const pool = require('../db');
const { adminEmail, dbState } = require('../config/server.config');

async function initDatabase() {
  console.log('Iniciando base de datos...');
  try {
    await pool.query(`
      CREATE TABLE IF NOT EXISTS usuarios (
        id SERIAL PRIMARY KEY,
        nombre VARCHAR(80) NOT NULL,
        email VARCHAR(120) UNIQUE NOT NULL,
        role VARCHAR(16) NOT NULL DEFAULT 'user' CHECK (role IN ('admin', 'user')),
        password_hash TEXT NOT NULL,
        created_at TIMESTAMP DEFAULT NOW()
      )
    `);

    await pool.query(`
      ALTER TABLE usuarios
      ADD COLUMN IF NOT EXISTS role VARCHAR(16) NOT NULL DEFAULT 'user'
    `);

    await pool.query(`
      ALTER TABLE usuarios
      ADD COLUMN IF NOT EXISTS mfa_enabled BOOLEAN NOT NULL DEFAULT FALSE
    `);

    await pool.query(`
      ALTER TABLE usuarios
      ADD COLUMN IF NOT EXISTS mfa_secret TEXT
    `);

    await pool.query(`
      ALTER TABLE usuarios
      ADD COLUMN IF NOT EXISTS mfa_temp_secret TEXT
    `);

    await pool.query(`
      ALTER TABLE usuarios
      ADD COLUMN IF NOT EXISTS activo BOOLEAN NOT NULL DEFAULT TRUE
    `);

    await pool.query(`
      ALTER TABLE usuarios
      ADD COLUMN IF NOT EXISTS intentos_fallidos INT NOT NULL DEFAULT 0
    `);

    await pool.query(`
      ALTER TABLE usuarios
      ADD COLUMN IF NOT EXISTS bloqueado_hasta TIMESTAMP DEFAULT NULL
    `);

    await pool.query(`
      ALTER TABLE usuarios
      ADD COLUMN IF NOT EXISTS permisos TEXT[] NOT NULL DEFAULT '{}'
    `);

    await pool.query(`
      CREATE TABLE IF NOT EXISTS bitacora (
        id SERIAL PRIMARY KEY,
        usuario VARCHAR(120) NOT NULL,
        fecha DATE NOT NULL DEFAULT CURRENT_DATE,
        hora TIME NOT NULL DEFAULT CURRENT_TIME,
        ip_address VARCHAR(45) NOT NULL,
        accion VARCHAR(255) NOT NULL
      )
    `);

    await pool.query(`
      UPDATE usuarios
      SET role = CASE
        WHEN LOWER(email) = $1 THEN 'admin'
        ELSE 'user'
      END
      WHERE role IS NULL OR role NOT IN ('admin', 'user')
    `, [adminEmail]);

    console.log('Tabla usuarios verificada');

    await pool.query(`
      CREATE TABLE IF NOT EXISTS tipos_arma (
        id SERIAL PRIMARY KEY,
        nombre VARCHAR(60) NOT NULL UNIQUE,
        created_at TIMESTAMP NOT NULL DEFAULT NOW()
      )
    `);
    console.log('Tabla tipos_arma verificada');

    await pool.query(`
      CREATE TABLE IF NOT EXISTS armas (
        id SERIAL PRIMARY KEY,
        nombre VARCHAR(120) NOT NULL UNIQUE,
        tipo_id INT REFERENCES tipos_arma(id) ON DELETE SET NULL,
        rareza SMALLINT NOT NULL DEFAULT 1 CHECK (rareza BETWEEN 1 AND 5),
        peso NUMERIC(5,2) NOT NULL DEFAULT 0,
        escalado VARCHAR(40),
        descripcion TEXT,
        created_at TIMESTAMP NOT NULL DEFAULT NOW(),
        updated_at TIMESTAMP NOT NULL DEFAULT NOW()
      )
    `);
    console.log('Tabla armas verificada');

    await pool.query(`
      CREATE TABLE IF NOT EXISTS clases (
        id SERIAL PRIMARY KEY,
        nombre VARCHAR(60) NOT NULL UNIQUE,
        enfoque VARCHAR(80) NOT NULL,
        vigor SMALLINT NOT NULL DEFAULT 10,
        mente SMALLINT NOT NULL DEFAULT 10,
        resistencia SMALLINT NOT NULL DEFAULT 10,
        fuerza SMALLINT NOT NULL DEFAULT 10,
        destreza SMALLINT NOT NULL DEFAULT 10,
        inteligencia SMALLINT NOT NULL DEFAULT 10,
        fe SMALLINT NOT NULL DEFAULT 10,
        arcano SMALLINT NOT NULL DEFAULT 10,
        descripcion TEXT,
        created_at TIMESTAMP NOT NULL DEFAULT NOW()
      )
    `);
    console.log('Tabla clases verificada');

    await pool.query(`
      CREATE TABLE IF NOT EXISTS armaduras (
        id SERIAL PRIMARY KEY,
        nombre VARCHAR(120) NOT NULL UNIQUE,
        categoria VARCHAR(50) NOT NULL,
        peso NUMERIC(5,2) NOT NULL DEFAULT 0,
        defensa_fisica NUMERIC(6,2) NOT NULL DEFAULT 0,
        defensa_magica NUMERIC(6,2) NOT NULL DEFAULT 0,
        descripcion TEXT,
        created_at TIMESTAMP NOT NULL DEFAULT NOW()
      )
    `);
    console.log('Tabla armaduras verificada');

    await pool.query(`
      CREATE TABLE IF NOT EXISTS hechizos (
        id SERIAL PRIMARY KEY,
        nombre VARCHAR(120) NOT NULL UNIQUE,
        costo_fp SMALLINT NOT NULL DEFAULT 0,
        requisitos VARCHAR(120),
        descripcion TEXT,
        created_at TIMESTAMP NOT NULL DEFAULT NOW()
      )
    `);
    console.log('Tabla hechizos verificada');

    await pool.query(`
      CREATE TABLE IF NOT EXISTS milagros (
        id SERIAL PRIMARY KEY,
        nombre VARCHAR(120) NOT NULL UNIQUE,
        costo_fp SMALLINT NOT NULL DEFAULT 0,
        requisitos VARCHAR(120),
        descripcion TEXT,
        created_at TIMESTAMP NOT NULL DEFAULT NOW()
      )
    `);
    console.log('Tabla milagros verificada');

    await pool.query(`
      CREATE TABLE IF NOT EXISTS talismanes (
        id SERIAL PRIMARY KEY,
        nombre VARCHAR(120) NOT NULL UNIQUE,
        efecto TEXT NOT NULL,
        ubicacion TEXT,
        created_at TIMESTAMP NOT NULL DEFAULT NOW()
      )
    `);
    console.log('Tabla talismanes verificada');

    await pool.query(`
      CREATE TABLE IF NOT EXISTS personajes (
        id SERIAL PRIMARY KEY,
        nombre VARCHAR(120) NOT NULL UNIQUE,
        faccion VARCHAR(120),
        zona VARCHAR(120),
        descripcion TEXT,
        created_at TIMESTAMP NOT NULL DEFAULT NOW()
      )
    `);
    console.log('Tabla personajes verificada');

    await pool.query(`
      CREATE TABLE IF NOT EXISTS builds (
        id SERIAL PRIMARY KEY,
        nombre VARCHAR(120) NOT NULL UNIQUE,
        enfoque VARCHAR(80) NOT NULL,
        nivel_recomendado VARCHAR(40),
        distribucion_puntos VARCHAR(180),
        descripcion TEXT,
        created_at TIMESTAMP NOT NULL DEFAULT NOW()
      )
    `);
    console.log('Tabla builds verificada');

    await pool.query(`
      ALTER TABLE builds
      ADD COLUMN IF NOT EXISTS nivel_recomendado VARCHAR(40)
    `);

    await pool.query(`
      ALTER TABLE builds
      ADD COLUMN IF NOT EXISTS distribucion_puntos VARCHAR(180)
    `);

    // Práctica 9: Conexiones y pruebas de base de datos entre dispositivos con la misma aplicación
    await pool.query(`
      CREATE TABLE IF NOT EXISTS incidencias (
        id VARCHAR(36) PRIMARY KEY,
        titulo VARCHAR(140) NOT NULL CHECK (LENGTH(TRIM(titulo)) > 0),
        descripcion TEXT NOT NULL,
        prioridad VARCHAR(20) NOT NULL DEFAULT 'Media' CHECK (prioridad IN ('Baja', 'Media', 'Alta', 'Crítica')),
        estado VARCHAR(20) NOT NULL DEFAULT 'Abierta' CHECK (estado IN ('Abierta', 'En Proceso', 'Resuelta', 'Cerrada')),
        asignado_a VARCHAR(80) NOT NULL DEFAULT 'Sin Asignar',
        dispositivo_origen VARCHAR(80) NOT NULL,
        usuario_email VARCHAR(120) NOT NULL,
        usuario_nombre VARCHAR(80) NOT NULL,
        notas_resolucion TEXT,
        version INT NOT NULL DEFAULT 1,
        created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
        updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
      )
    `);
    console.log('Tabla incidencias (Práctica 9) verificada en Neon Cloud');

    dbState.databaseAvailable = true;
    console.log('Base de datos iniciada correctamente');
  } catch (error) {
    console.error('Error al inicializar la base de datos:', error.message);
    dbState.databaseAvailable = false;
  }
}

module.exports = {
  initDatabase
};
