require('dotenv').config();
const express = require('express');
const cors = require('cors');

const { serverPort, serverHost, corsOptions } = require('./config/server.config');
const { initDatabase } = require('./services/db-init.service');
const { startWikiWatcher } = require('./services/wiki-watcher.service');

const authRouter = require('./routes/auth.routes');
const adminRouter = require('./routes/admin.routes');
const armasRouter = require('./routes/armas.routes');
const wikiRouter = require('./routes/wiki.routes');
const syncRouter = require('./routes/sync.routes');
const incidenciasRouter = require('./routes/incidencias.routes');

const app = express();

// Middlewares globales
app.use(cors(corsOptions));
app.use(express.json());

// Endpoints base de salud
app.get('/', (req, res) => {
  res.status(200).send('AEGIS Wiki API OK');
});

app.get('/health', (req, res) => {
  res.status(200).json({ status: 'ok' });
});

// Enrutadores modulares
app.use('/auth', authRouter);
app.use('/admin', adminRouter);
app.use(armasRouter);
app.use(wikiRouter);
app.use(syncRouter);
app.use(incidenciasRouter);

// Arranque del servidor y servicios en segundo plano
async function startServer() {
  try {
    await initDatabase();
    startWikiWatcher();
    app.listen(serverPort, serverHost, () => {
      console.log(`Servidor AEGIS corriendo en ${serverHost}:${serverPort}`);
    });
  } catch (error) {
    console.error('Error al arrancar el servidor:', error.message);
    process.exitCode = 1;
  }
}

// eslint-disable-next-line unicorn/prefer-top-level-await
startServer();
