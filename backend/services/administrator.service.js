const Administrator = require('../models/Administrator');

async function createAdministrator(data) {
  const existing = await Administrator.findOne({ email: data.email });
  if (existing) {
    const err = new Error('Administrateur déjà existant');
    err.status = 409;
    throw err;
  }
  const admin = new Administrator(data);
  await admin.save();
  return admin;
}

async function getAllAdministrators() {
  return Administrator.find();
}

module.exports = { createAdministrator, getAllAdministrators }; 