const User = require('../models/User');
const Preference = require('../models/Preference');
const Availability = require('../models/Availability');
const DataDuplicationError = require('../errors/DataDuplicationError');
const NotFoundError = require('../errors/NotFoundError');
const BadRequestError = require('../errors/BadRequestError');
const DataInvalidError = require('../errors/DataInvalidError');
const crypto = require('crypto');
const { getUsersNear } = require('./location.service');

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
    .select('name email photo preferences role location')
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

// Obtenir le profil public d'un utilisateur (sans informations sensibles)
async function getPublicProfile(userId) {
  const user = await User.findById(userId)
    .populate('preferences', 'name description')
    .populate('availability', 'dayOfWeek startTime endTime')
    .select('-password -invitationToken -__v');
  
  if (!user) {
    return null;
  }

  return user;
}

// Obtenir les statistiques d'un utilisateur
async function getUserStats(userId) {
  const Activity = require('../models/Activity');
  const Message = require('../models/Message');
  
  // Vérifier que l'utilisateur existe
  const user = await User.findById(userId);
  if (!user) {
    return null;
  }

  // Statistiques des activités
  const totalActivities = await Activity.countDocuments({
    $or: [
      { creator: userId },
      { participants: userId }
    ]
  });

  const createdActivities = await Activity.countDocuments({ creator: userId });
  const participatedActivities = await Activity.countDocuments({ 
    participants: userId,
    creator: { $ne: userId }
  });

  // Statistiques des messages
  const totalMessages = await Message.countDocuments({ sender: userId });

  // Activités récentes (5 dernières)
  const recentActivities = await Activity.find({
    $or: [
      { creator: userId },
      { participants: userId }
    ]
  })
  .sort({ createdAt: -1 })
  .limit(5)
  .select('title date category');

  return {
    totalActivities,
    createdActivities,
    participatedActivities,
    totalMessages,
    recentActivities,
    memberSince: user.createdAt
  };
}

async function searchUsers(query, excludeUserId) {
  // Recherche par nom ou email, insensible à la casse, hors soi-même
  return User.find({
    $and: [
      { _id: { $ne: excludeUserId } },
      {
        $or: [
          { name: { $regex: query, $options: 'i' } },
          { email: { $regex: query, $options: 'i' } }
        ]
      }
    ]
  }).select('name email photo preferences role');
}

async function suggestUsers(userId) {
  // Récupérer les préférences de l'utilisateur courant
  const me = await User.findById(userId).select('preferences');
  if (!me || !me.preferences || me.preferences.length === 0) return [];
  // Suggérer les utilisateurs ayant au moins une préférence en commun, hors soi-même
  return User.find({
    _id: { $ne: userId },
    preferences: { $in: me.preferences }
  }).select('name email photo preferences role');
}

async function suggestUsersByDistance(userId, longitude, latitude, maxDistance) {
  const me = await User.findById(userId).select('preferences');
  if (!me || !me.preferences || me.preferences.length === 0) return [];
  // Utilisateurs proches avec distance
  const nearby = await User.aggregate([
    {
      $geoNear: {
        near: { type: 'Point', coordinates: [longitude, latitude] },
        distanceField: 'distance',
        maxDistance: maxDistance,
        spherical: true,
        query: {
          _id: { $ne: userId },
          preferences: { $in: me.preferences }
        }
      }
    },
    {
      $project: {
        _id: 1,
        name: 1,
        email: 1,
        photo: 1,
        preferences: 1,
        role: 1,
        distance: 1
      }
    }
  ]);
  return nearby;
}

async function addFavorite(userId, activityId) {
  const user = await User.findById(userId);
  if (!user) throw new NotFoundError('Utilisateur non trouvé');
  if (!user.favorites) user.favorites = [];
  if (!user.favorites.includes(activityId)) {
    user.favorites.push(activityId);
    await user.save();
  }
  return user.favorites;
}

async function removeFavorite(userId, activityId) {
  const user = await User.findById(userId);
  if (!user) throw new NotFoundError('Utilisateur non trouvé');
  user.favorites = (user.favorites || []).filter(fav => fav.toString() !== activityId.toString());
  await user.save();
  return user.favorites;
}

async function getFavorites(userId) {
  const user = await User.findById(userId).populate('favorites');
  if (!user) throw new NotFoundError('Utilisateur non trouvé');
  return user.favorites || [];
}

module.exports = { 
  createUser, 
  getUserById, 
  updateUser, 
  deleteUser, 
  createAdmin, 
  getAllUsers, 
  changePassword,
  getPublicProfile,
  getUserStats,
  searchUsers,
  suggestUsers,
  suggestUsersByDistance,
  addFavorite,
  removeFavorite,
  getFavorites,
}; 