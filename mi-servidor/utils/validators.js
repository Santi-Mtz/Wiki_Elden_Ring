function isValidEmail(email) {
  return /^\S+@\S+\.\S+$/.test(email);
}

function isStrongPassword(password) {
  if (!password || password.length < 8) return false;
  const hasUpperCase = /[A-Z]/.test(password);
  const hasLowerCase = /[a-z]/.test(password);
  const hasNumbers = /\d/.test(password);
  const hasSpecial = /[\W_]/.test(password);
  return hasUpperCase && hasLowerCase && hasNumbers && hasSpecial;
}

function buildSessionUser(user) {
  return {
    id: user.id,
    nombre: user.nombre,
    email: user.email,
    role: user.role,
    mfaEnabled: Boolean(user.mfa_enabled)
  };
}

module.exports = {
  isValidEmail,
  isStrongPassword,
  buildSessionUser
};
