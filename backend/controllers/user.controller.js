const Preference = require('../models/Preference');
const Availability = require('../models/Availability');
const userService = require('../services/user.service');
const User = require('../models/User');
const catchAsync = require('../utils/catchAsync');
const AppError = require('../errors/AppError');
const crypto = require('crypto');
const nodemailer = require('nodemailer');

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
  const users = await User.find()
    .populate('preferences')
    .populate('availability');
  res.json(users);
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
  const user = await User.findById(req.user._id)
    .populate('preferences')
    .populate('availability');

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

  // Vérifie si l'utilisateur existe déjà
  const existingUser = await User.findOne({ email });
  if (existingUser) {
    throw new AppError('Un utilisateur avec cet email existe déjà', 400);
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

  // Exemple d'URL d'invitation (à envoyer par email)
  const invitationUrl = `http://localhost:8080/#/invitation?token=${invitationToken}`;

  // Envoi de l'email d'invitation via Nodemailer (Gmail)
  const transporter = nodemailer.createTransport({
    service: 'gmail',
    auth: {
      user: 'ousemahafsi@gmail.com',
      pass: 'cxqv ulna ozri jygo'
    }
  });

  const mailOptions = {
    from: 'ousemahafsi@gmail.com',
    to: email,
    subject: 'Invitation à devenir administrateur Planningo',
    text: `Bonjour,\n\nVous avez été invité comme administrateur sur Planningo.\nCliquez sur ce lien pour définir votre mot de passe et activer votre compte :\n${invitationUrl}\n\nCe lien est à usage unique.\n\nL'équipe Planningo`
  };

  await transporter.sendMail(mailOptions);

  res.status(201).json({
    message: 'Administrateur créé. Un email d\'invitation a été envoyé.',
    invitationUrl,
    user
  });
}); 