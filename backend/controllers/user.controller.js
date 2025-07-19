const Preference = require('../models/Preference');
const Availability = require('../models/Availability');
const userService = require('../services/user.service');
const catchAsync = require('../middleware/catchAsync');
const AppError = require('../errors/AppError');
const crypto = require('crypto');
const nodemailer = require('nodemailer');
const mailer = require('../utils/mailer');
const bcrypt = require('bcryptjs');

exports.createUser = catchAsync(async (req, res, next) => {
  const { name, email, password, location, preferences, availability } = req.body;

  // Contrôle de saisie
  if (!name || !email || !password || !location) {
    throw new AppError('Champs obligatoires manquants', 400);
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
    throw new AppError('Format de location invalide. Utilisez {latitude, longitude} ou {type: "Point", coordinates: [longitude, latitude]}', 400);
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
    throw new AppError('Utilisateur non trouvé', 404);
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
      throw new AppError('Format de location invalide. Utilisez {latitude, longitude} ou {type: "Point", coordinates: [longitude, latitude]}', 400);
    }
    // Add location back to updateData after validation
    updateData.location = location;
  }

  const updatedUser = await userService.updateUser(id, updateData);

  if (!updatedUser) {
    throw new AppError('Utilisateur non trouvé', 404);
  }

  res.status(200).json({ message: 'Utilisateur mis à jour avec succès', user: updatedUser });
});

exports.deleteUser = catchAsync(async (req, res, next) => {
  const deletedUser = await userService.deleteUser(req.params.id);

  if (!deletedUser) {
    throw new AppError('Utilisateur non trouvé', 404);
  }

  res.status(204).json({ message: 'Utilisateur supprimé avec succès', data: null });
});

exports.getMe = catchAsync(async (req, res, next) => {
  const user = await userService.getUserById(req.user._id);

  if (!user) {
    throw new AppError('Utilisateur non trouvé', 404);
  }

  res.status(200).json({
    message: 'Profil utilisateur récupéré avec succès',
    user
  });
});

exports.createAdmin = catchAsync(async (req, res, next) => {
  const { name, email, location } = req.body;

  if (!name || !email) {
    throw new AppError('Nom et email sont obligatoires', 400);
  }

  let user, invitationToken;
  try {
    ({ user, invitationToken } = await userService.createAdmin({ name, email, location }));
  } catch (err) {
    throw new AppError(err.message, 400);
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
  if (!updatedUser) throw new AppError('Utilisateur non trouvé', 404);
  res.status(200).json({ message: 'Profil mis à jour', user: updatedUser });
});

exports.updatePhoto = catchAsync(async (req, res, next) => {
  if (!req.file) {
    throw new AppError('Aucun fichier envoyé', 400);
  }
  const user = await userService.updateUser(req.user._id, { photo: `/uploads/${req.file.filename}` });
  if (!user) throw new AppError('Utilisateur non trouvé', 404);
  res.status(200).json({ message: 'Photo de profil mise à jour', photo: user.photo });
});

exports.changePassword = catchAsync(async (req, res, next) => {
  const userId = req.user._id;
  const { oldPassword, newPassword } = req.body;
  if (!oldPassword || !newPassword) {
    throw new AppError('Ancien et nouveau mot de passe requis', 400);
  }
  let user;
  try {
    user = await userService.changePassword(userId, oldPassword, newPassword);
  } catch (err) {
    if (err.message === 'User not found') {
      throw new AppError('Utilisateur non trouvé', 404);
    } else if (err.message === 'Incorrect old password') {
      throw new AppError('Ancien mot de passe incorrect', 400);
    } else {
      throw new AppError(err.message, 400);
    }
  }
  res.status(200).json({ message: 'Mot de passe changé avec succès' });
}); 