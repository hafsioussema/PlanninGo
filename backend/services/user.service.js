const User = require('../models/User');
const Preference = require('../models/Preference');
const Availability = require('../models/Availability');
const DataDuplicationError = require('../errors/DataDuplicationError');
const NotFoundError = require('../errors/NotFoundError');
const BadRequestError = require('../errors/BadRequestError');
const DataInvalidError = require('../errors/DataInvalidError');
const crypto = require('crypto');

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

async function getUserById(id, includePassword = false) {
  const query = User.findById(id)
    .populate('preferences')
    .populate('availability');
  if (includePassword) {
    query.select('+password');
  }
  return query;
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

async function createAdmin({ name, email, location }) {
  // Vérifie si l'utilisateur existe déjà
  const existingUser = await User.findOne({ email });
  if (existingUser) {
    throw new DataDuplicationError('Un utilisateur avec cet email existe déjà');
  }

  // Génère un token d'invitation unique
  const invitationToken = crypto.randomBytes(32).toString('hex');

  // Crée l'utilisateur admin sans mot de passe
  const user = await User.create({
    name,
    email,
    location,
    role: 'admin',
    invitationToken
  });

  return { user, invitationToken };
}

/**
 * Récupère les utilisateurs avec pagination, tri et filtrage
 * @param {Object} options - { page, limit, sort, email, name }
 */
async function getAllUsers(options = {}) {
  const { page = 1, limit = 10, sort = '-createdAt', email, name } = options;
  const filter = {};
  if (email) filter.email = { $regex: email, $options: 'i' };
  if (name) filter.name = { $regex: name, $options: 'i' };

  const skip = (page - 1) * limit;
  const users = await User.find(filter)
    .populate('preferences')
    .populate('availability')
    .sort(sort)
    .skip(skip)
    .limit(Number(limit));

  const total = await User.countDocuments(filter);

  return {
    results: users.length,
    total,
    page: Number(page),
    limit: Number(limit),
    users
  };
}

async function changePassword(userId, oldPassword, newPassword) {
  const user = await getUserById(userId, true); // include password
  if (!user) throw new NotFoundError('User not found');
  const isMatch = await require('bcryptjs').compare(oldPassword, user.password);
  if (!isMatch) throw new BadRequestError('Incorrect old password');
  const hashed = await require('bcryptjs').hash(newPassword, 12);
  user.password = hashed;
  await user.save();
  return user;
}

module.exports = { createUser, getUserById, updateUser, deleteUser, createAdmin, getAllUsers, changePassword }; 