const Preference = require('../models/Preference');
const Availability = require('../models/Availability');
const userService = require('../services/user.service');
const catchAsync = require('../middleware/catchAsync');
const AppError = require('../errors/AppError');
const crypto = require('crypto');
const nodemailer = require('nodemailer');
const mailer = require('../utils/mailer');
const bcrypt = require('bcryptjs');
const BadRequestError = require('../errors/BadRequestError');
const NotFoundError = require('../errors/NotFoundError');
const mongoose = require('mongoose');

exports.createUser = catchAsync(async (req, res, next) => {
  const { name, email, password, location, preferences, availability } = req.body;

  // Contrôle de saisie
  if (!name || !email || !password || !location) {
    throw new BadRequestError('Champs obligatoires manquants');
  }

  // Validate location format (either latitude/longitude or GeoJSON Point)
  const isValidLocation = (
    (location.latitude !== undefined && location.longitude !== undefined &&
     typeof location.latitude === 'number' && typeof location.longitude === 'number') ||
    (location.type === 'Point' && Array.isArray(location.coordinates) &&
     location.coordinates.length === 2 &&
     typeof location.coordinates[0] === 'number' && typeof location.coordinates[1] === 'number')
  );

  if (!isValidLocation) {
    throw new BadRequestError('Format de location invalide. Utilisez {latitude, longitude} ou {type: "Point", coordinates: [longitude, latitude]}');
  }

  // Appel au service
  const user = await userService.createUser({ name, email, password, location, preferences, availability });
  res.status(201).json({ message: 'Utilisateur créé', user });
});

exports.getAllUsers = catchAsync(async (req, res, next) => {
  const { page, limit, sort, email, name } = req.query;
  const result = await userService.getAllUsers({ page, limit, sort, email, name });
  res.json(result);
});

exports.getUserById = catchAsync(async (req, res, next) => {
  const user = await userService.getUserById(req.params.id);

  if (!user) {
    throw new NotFoundError('Utilisateur non trouvé');
  }

  res.status(200).json({ message: 'Utilisateur récupéré avec succès', user });
});

exports.updateUser = catchAsync(async (req, res, next) => {
  const { id } = req.params;
  const { location, ...updateData } = req.body;

  // Validate location format if provided
  if (location) {
    const isValidLocation = (
      (location.latitude !== undefined && location.longitude !== undefined &&
       typeof location.latitude === 'number' && typeof location.longitude === 'number') ||
      (location.type === 'Point' && Array.isArray(location.coordinates) &&
       location.coordinates.length === 2 &&
       typeof location.coordinates[0] === 'number' && typeof location.coordinates[1] === 'number')
    );

    if (!isValidLocation) {
      throw new BadRequestError('Format de location invalide. Utilisez {latitude, longitude} ou {type: "Point", coordinates: [longitude, latitude]}');
    }
    // Add location back to updateData after validation
    updateData.location = location;
  }

  const updatedUser = await userService.updateUser(id, updateData);

  if (!updatedUser) {
    throw new NotFoundError('Utilisateur non trouvé');
  }

  res.status(200).json({ message: 'Utilisateur mis à jour avec succès', user: updatedUser });
});

exports.deleteUser = catchAsync(async (req, res, next) => {
  const deletedUser = await userService.deleteUser(req.params.id);

  if (!deletedUser) {
    throw new NotFoundError('Utilisateur non trouvé');
  }

  res.status(204).json({ message: 'Utilisateur supprimé avec succès', data: null });
});

exports.getMe = catchAsync(async (req, res, next) => {
  const user = await userService.getUserById(req.user._id);

  if (!user) {
    throw new NotFoundError('Utilisateur non trouvé');
  }

  res.status(200).json({
    message: 'Profil utilisateur récupéré avec succès',
    user
  });
});

exports.createAdmin = catchAsync(async (req, res, next) => {
  const { name, email, location } = req.body;

  if (!name || !email) {
    throw new BadRequestError('Nom et email sont obligatoires');
  }

  let user, invitationToken;
  try {
    ({ user, invitationToken } = await userService.createAdmin({ name, email, location }));
  } catch (err) {
    throw new BadRequestError(err.message);
  }

  const invitationUrl = `http://localhost:8080/#/invitation?token=${invitationToken}`;
  const mailOptions = {
    from: 'ousemahafsi@gmail.com',
    to: email,
    subject: 'Invitation à devenir administrateur Planningo',
    text: `Bonjour,\n\nVous avez été invité comme administrateur sur Planningo.\nCliquez sur ce lien pour définir votre mot de passe et activer votre compte :\n${invitationUrl}\n\nCe lien est à usage unique.\n\nL'équipe Planningo`
  };

  await mailer.sendMail(mailOptions);

  res.status(201).json({
    message: "Administrateur créé. Un email d'invitation a été envoyé.",
    invitationUrl,
    user
  });
});

exports.updateMe = catchAsync(async (req, res, next) => {
  // On ne permet pas de changer le mot de passe ici
  const allowedFields = ['name', 'email', 'location', 'preferences', 'availability'];
  const updateData = {};
  for (const field of allowedFields) {
    if (req.body[field] !== undefined) {
      updateData[field] = req.body[field];
    }
  }
  const updatedUser = await userService.updateUser(req.user._id, updateData);
  if (!updatedUser) throw new NotFoundError('Utilisateur non trouvé');
  res.status(200).json({ message: 'Profil mis à jour', user: updatedUser });
});

exports.updatePhoto = catchAsync(async (req, res, next) => {
  if (!req.file) {
    throw new BadRequestError('Aucun fichier envoyé');
  }
  const user = await userService.updateUser(req.user._id, { photo: `/uploads/${req.file.filename}` });
  if (!user) throw new NotFoundError('Utilisateur non trouvé');
  res.status(200).json({ message: 'Photo de profil mise à jour', photo: user.photo });
});

exports.changePassword = catchAsync(async (req, res, next) => {
  const userId = req.user._id;
  const { oldPassword, newPassword } = req.body;
  if (!oldPassword || !newPassword) {
    throw new BadRequestError('Ancien et nouveau mot de passe requis');
  }
  let user;
  try {
    user = await userService.changePassword(userId, oldPassword, newPassword);
  } catch (err) {
    if (err.message === 'User not found') {
      throw new NotFoundError('Utilisateur non trouvé');
    } else if (err.message === 'Incorrect old password') {
      throw new BadRequestError('Ancien mot de passe incorrect');
    } else {
      throw new BadRequestError(err.message);
    }
  }
  res.status(200).json({ message: 'Mot de passe changé avec succès' });
});

// Obtenir le profil public d'un utilisateur
exports.getPublicProfile = catchAsync(async (req, res, next) => {
  const { userId } = req.params;
  
  const user = await userService.getPublicProfile(userId);
  
  if (!user) {
    throw new NotFoundError('Utilisateur non trouvé');
  }

  res.status(200).json({
    message: 'Profil public récupéré avec succès',
    user
  });
});

// Obtenir les statistiques d'un utilisateur
exports.getUserStats = catchAsync(async (req, res, next) => {
  const { userId } = req.params;
  
  const stats = await userService.getUserStats(userId);
  
  if (!stats) {
    throw new NotFoundError('Utilisateur non trouvé');
  }

  res.status(200).json({
    message: 'Statistiques utilisateur récupérées avec succès',
    stats
  });
});

// Mettre à jour les préférences de l'utilisateur
exports.updatePreferences = catchAsync(async (req, res, next) => {
  const { preferences } = req.body;
  
  if (!preferences || !Array.isArray(preferences)) {
    throw new BadRequestError('Préférences invalides');
  }

  const updatedUser = await userService.updateUser(req.user._id, { preferences });
  
  if (!updatedUser) {
    throw new NotFoundError('Utilisateur non trouvé');
  }

  res.status(200).json({
    message: 'Préférences mises à jour avec succès',
    user: updatedUser
  });
});

// Marquer l'onboarding comme terminé
exports.markOnboardingComplete = catchAsync(async (req, res, next) => {
  const { onboardingCompleted } = req.body;
  
  const updatedUser = await userService.updateUser(req.user._id, { onboardingCompleted });
  
  if (!updatedUser) {
    throw new NotFoundError('Utilisateur non trouvé');
  }

  res.status(200).json({
    message: 'Onboarding marqué comme terminé',
    user: updatedUser
  });
}); 

exports.searchUsers = catchAsync(async (req, res, next) => {
  const { query } = req.query;
  const userId = req.user._id;
  if (!query || query.trim() === '') {
    return res.json([]);
  }
  const users = await userService.searchUsers(query, userId);
  res.json(users);
});

exports.suggestUsers = catchAsync(async (req, res, next) => {
  const userId = req.user._id;
  const { longitude, latitude, maxDistance } = req.query;
  if (longitude && latitude && maxDistance) {
    const users = await userService.suggestUsersByDistance(
      userId,
      parseFloat(longitude),
      parseFloat(latitude),
      parseInt(maxDistance)
    );
    return res.json(users);
  }
  // fallback : suggestions classiques
  const users = await userService.suggestUsers(userId);
  res.json(users);
}); 

exports.addFavorite = catchAsync(async (req, res, next) => {
  const userId = req.user._id;
  const { activityId } = req.body;
  if (!mongoose.Types.ObjectId.isValid(activityId)) {
    throw new BadRequestError('ID activité invalide');
  }
  const favorites = await userService.addFavorite(userId, activityId);
  res.status(200).json({ message: 'Ajouté aux favoris', favorites });
});

exports.removeFavorite = catchAsync(async (req, res, next) => {
  const userId = req.user._id;
  const { activityId } = req.body;
  if (!mongoose.Types.ObjectId.isValid(activityId)) {
    throw new BadRequestError('ID activité invalide');
  }
  const favorites = await userService.removeFavorite(userId, activityId);
  res.status(200).json({ message: 'Retiré des favoris', favorites });
});

exports.getFavorites = catchAsync(async (req, res, next) => {
  const userId = req.user._id;
  const favorites = await userService.getFavorites(userId);
  res.status(200).json({ favorites });
}); 