const Preference = require('../models/Preference');

async function createPreference({ name }) {
  const existing = await Preference.findOne({ name });
  if (existing) {
    const err = new Error('Préférence déjà existante');
    err.status = 409;
    throw err;
  }
  const pref = new Preference({ name });
  await pref.save();
  return pref;
}

async function getAllPreferences() {
  return Preference.find();
}

module.exports = { createPreference, getAllPreferences }; 