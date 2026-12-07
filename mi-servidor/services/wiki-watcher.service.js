const pool = require('../db');
const { watchedTables, dbState } = require('../config/server.config');

const wikiSseClients = new Set();
let lastWikiSignatures = null;

function broadcastWikiUpdate(payload) {
  const message = `data: ${JSON.stringify(payload)}\n\n`;
  for (const client of wikiSseClients) {
    try {
      client.write(message);
    } catch (err) {
      console.error('Error enviando SSE wiki update:', err.message);
    }
  }
}

async function getTableSignature(tableName) {
  const result = await pool.query(
    `
      SELECT COALESCE(md5(string_agg(row_text, '|' ORDER BY row_text)), '') AS signature
      FROM (
        SELECT row_to_json(t)::text AS row_text
        FROM ${tableName} t
      ) rows
    `
  );

  return result.rows[0]?.signature ?? '';
}

async function computeWikiSignatures() {
  if (!dbState.databaseAvailable) {
    return null;
  }

  const signatures = {};
  for (const tableName of watchedTables) {
    signatures[tableName] = await getTableSignature(tableName);
  }

  return signatures;
}

function getChangedTables(previousSignatures, currentSignatures) {
  const changed = [];
  for (const tableName of watchedTables) {
    if (previousSignatures[tableName] !== currentSignatures[tableName]) {
      changed.push(tableName);
    }
  }
  return changed;
}

function startWikiWatcher() {
  let running = false;

  setInterval(async () => {
    if (running || !dbState.databaseAvailable) {
      return;
    }

    running = true;
    try {
      const currentSignatures = await computeWikiSignatures();
      if (!currentSignatures) {
        return;
      }

      if (!lastWikiSignatures) {
        lastWikiSignatures = currentSignatures;
        return;
      }

      const changedTables = getChangedTables(lastWikiSignatures, currentSignatures);
      if (changedTables.length > 0) {
        lastWikiSignatures = currentSignatures;
        broadcastWikiUpdate({
          type: 'wiki-update',
          timestamp: new Date().toISOString(),
          tables: changedTables
        });
      }
    } catch (error) {
      console.error('Error detectando cambios en la wiki:', error.message);
    } finally {
      running = false;
    }
  }, 3000);

  setInterval(() => {
    broadcastWikiUpdate({
      type: 'heartbeat',
      timestamp: new Date().toISOString()
    });
  }, 25000);
}

module.exports = {
  wikiSseClients,
  broadcastWikiUpdate,
  startWikiWatcher
};
