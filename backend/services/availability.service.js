const Availability = require('../models/Availability');

async function createAvailability({ name }) {
  const existing = await Availability.findOne({ name });
  if (existing) {
    const err = new Error('Disponibilité déjà existante');
    err.status = 409;
    throw err;
  }
  const avail = new Availability({ name });
  await avail.save();
  return avail;
}

async function getAllAvailability() {
  return Availability.find();
}

module.exports = { createAvailability, getAllAvailability }; 