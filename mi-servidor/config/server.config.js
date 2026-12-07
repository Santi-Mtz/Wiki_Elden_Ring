require('dotenv').config();

const serverPort = Number(process.env.PORT || 3000);
const serverHost = String(process.env.HOST || '0.0.0.0');
const adminEmail = String(process.env.ADMIN_EMAIL || 'admin@aegis.com').trim().toLowerCase();
const jwtSecret = process.env.JWT_SECRET || 'aegis_secret_key_123456';

const allowedOrigins = [
  'http://localhost:4200',
  'http://127.0.0.1:4200',
  ...String(process.env.CORS_ORIGINS || '')
    .split(',')
    .map((value) => value.trim())
    .filter(Boolean)
];

const corsOptions = {
  origin(origin, callback) {
    if (!origin || allowedOrigins.includes(origin)) {
      callback(null, true);
      return;
    }
    callback(new Error('Origen no permitido por CORS'));
  }
};

const watchedTables = [
  'armas',
  'armaduras',
  'hechizos',
  'milagros',
  'clases',
  'talismanes',
  'personajes',
  'builds'
];

const dbState = {
  databaseAvailable: false
};

module.exports = {
  serverPort,
  serverHost,
  adminEmail,
  jwtSecret,
  allowedOrigins,
  corsOptions,
  watchedTables,
  dbState
};
