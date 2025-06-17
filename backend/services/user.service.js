const User = require('../models/User');
const Preference = require('../models/Preference');
const Availability = require('../models/Availability');
const DataDuplicationError = require('../errors/DataDuplicationError');
const DataInvalidError = require('../errors/DataInvalidError');

async function createUser({ name, email, password, location, preferences, availability }) {
  // Vérifie le format de l'email
  if (!/^[^@]+@[^@]+\.[^@]+$/.test(email)) {
    throw new DataInvalidError('Email invalide');
  }

  // Vérifie l'unicité de l'email
  const existingUser = await User.findOne({ email });
  if (existingUser) {
    throw new DataDuplicationError('Email déjà utilisé');
  }

  // Vérification des préférences
  if (Array.isArray(preferences) && preferences.length > 0) {
    const validPreferences = await Preference.find({ _id: { $in: preferences } });
    if (validPreferences.length !== preferences.length) {
      throw new DataInvalidError('Une ou plusieurs préférences sont invalides.');
    }
  }

  // Vérification des disponibilités
  if (Array.isArray(availability) && availability.length > 0) {
    const validAvailability = await Availability.find({ _id: { $in: availability } });
    if (validAvailability.length !== availability.length) {
      throw new DataInvalidError('Une ou plusieurs disponibilités sont invalides.');
    }
  }

  // Convert location to GeoJSON Point format if it's in latitude/longitude format
  let geoLocation = location;
  if (location && typeof location.latitude === 'number' && typeof location.longitude === 'number') {
    geoLocation = {
      type: 'Point',
      coordinates: [location.longitude, location.latitude] // GeoJSON uses [longitude, latitude] order
    };
  }

  const user = new User({
    name,
    email,
    password,
    location: geoLocation,
    preferences,
    availability
  });
  await user.save();
  return user;
}

async function getUserById(id) {
  return User.findById(id)
    .populate('preferences')
    .populate('availability');
}

async function updateUser(id, updateData) {
  // Handle location conversion if present in updateData
  if (updateData.location && typeof updateData.location.latitude === 'number' && typeof updateData.location.longitude === 'number') {
    updateData.location = {
      type: 'Point',
      coordinates: [updateData.location.longitude, updateData.location.latitude]
    };
  }

  return User.findByIdAndUpdate(id, updateData, { new: true, runValidators: true })
    .populate('preferences')
    .populate('availability');
}

async function deleteUser(id) {
  return User.findByIdAndDelete(id);
}

module.exports = { createUser, getUserById, updateUser, deleteUser }; 