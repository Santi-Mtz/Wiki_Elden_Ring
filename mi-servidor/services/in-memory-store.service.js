const crypto = require('node:crypto');

let inMemoryUserId = 1;
const inMemoryUsers = [];
const mfaLoginChallenges = new Map();

function createMfaChallenge(userId) {
  const token = crypto.randomBytes(24).toString('hex');
  const expiresAt = Date.now() + (2 * 60 * 1000);
  mfaLoginChallenges.set(token, { userId, expiresAt });
  return token;
}

function readMfaChallenge(token) {
  const challenge = mfaLoginChallenges.get(token);
  if (!challenge) {
    return null;
  }

  if (Date.now() > challenge.expiresAt) {
    mfaLoginChallenges.delete(token);
    return null;
  }

  return challenge;
}

setInterval(() => {
  const now = Date.now();
  for (const [token, challenge] of mfaLoginChallenges.entries()) {
    if (now > challenge.expiresAt) {
      mfaLoginChallenges.delete(token);
    }
  }
}, 30 * 1000);

module.exports = {
  inMemoryUsers,
  getInMemoryUserId: () => inMemoryUserId++,
  mfaLoginChallenges,
  createMfaChallenge,
  readMfaChallenge
};
