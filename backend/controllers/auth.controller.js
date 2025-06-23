const bcrypt = require('bcryptjs');
const User = require('../models/User');
const catchAsync = require('../utils/catchAsync');
const AppError = require('../errors/AppError');
const { generateToken } = require('../middleware/auth');

// Register user
exports.register = catchAsync(async (req, res, next) => {
  const { name, email, password, location } = req.body;

  // Empêcher l'utilisateur de définir le champ 'role' à l'inscription
  // Le rôle sera toujours 'user' pour une inscription normale

  // Validation des champs obligatoires
  if (!name || !email || !password) {
    throw new AppError('Nom, email et mot de passe sont obligatoires', 400);
  }

  // Vérifier si l'utilisateur existe déjà
  const existingUser = await User.findOne({ email });
  if (existingUser) {
    throw new AppError('Un utilisateur avec cet email existe déjà', 400);
  }

  // Hasher le mot de passe
  const salt = await bcrypt.genSalt(10);
  const hashedPassword = await bcrypt.hash(password, salt);

  // Créer l'utilisateur
  const userData = {
    name,
    email,
    password: hashedPassword,
    role: 'user' // Forcé à 'user' pour toute inscription normale
  };

  // Ajouter la location si fournie
  if (location) {
    userData.location = location;
  }

  const user = await User.create(userData);

  // Générer le token
  const token = generateToken(user._id);

  // Retourner la réponse sans le mot de passe
  const userResponse = {
    _id: user._id,
    name: user.name,
    email: user.email,
    location: user.location,
    preferences: user.preferences,
    availability: user.availability,
    role: user.role
  };

  res.status(201).json({
    success: true,
    message: 'Utilisateur créé avec succès',
    token,
    user: userResponse
  });
});

// Login user
exports.login = catchAsync(async (req, res, next) => {
  console.log('Requête login reçue', req.body);
  const { email, password } = req.body;

  // Validation des champs
  if (!email || !password) {
    throw new AppError('Email et mot de passe sont obligatoires', 400);
  }

  // Vérifier si l'utilisateur existe
  const user = await User.findOne({ email }).select('+password');
  if (!user) {
    throw new AppError('Email incorrect', 401);
  }

  const isPasswordValid = await bcrypt.compare(password, user.password);
  if (!isPasswordValid) {
    throw new AppError('Mot de passe incorrect', 401);
  }

  // Générer le token
  const token = generateToken(user._id);

  // Retourner la réponse sans le mot de passe
  const userResponse = {
    _id: user._id,
    name: user.name,
    email: user.email,
    location: user.location,
    preferences: user.preferences,
    availability: user.availability,
    role: user.role
  };

  res.status(200).json({
    success: true,
    message: 'Connexion réussie',
    token,
    user: userResponse
  });
});

// Get current user
exports.getMe = catchAsync(async (req, res, next) => {
  const user = await User.findById(req.user._id)
    .populate('preferences')
    .populate('availability');

  res.status(200).json({
    success: true,
    user
  });
});

// Logout (optionnel - côté client)
exports.logout = catchAsync(async (req, res, next) => {
  res.status(200).json({
    success: true,
    message: 'Déconnexion réussie'
  });
});

// Activate invitation
exports.activateInvitation = catchAsync(async (req, res, next) => {
  const { token, password } = req.body;
  if (!token || !password) {
    throw new AppError('Token et mot de passe sont obligatoires', 400);
  }
  const user = await User.findOne({ invitationToken: token });
  if (!user) {
    throw new AppError('Lien d\'invitation invalide ou expiré', 400);
  }
  // Hasher le mot de passe
  const salt = await bcrypt.genSalt(10);
  const hashedPassword = await bcrypt.hash(password, salt);
  user.password = hashedPassword;
  user.invitationToken = null;
  await user.save();
  res.status(200).json({ message: 'Mot de passe défini avec succès. Vous pouvez maintenant vous connecter.' });
}); 