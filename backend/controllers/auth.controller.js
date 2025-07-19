const bcrypt = require('bcryptjs');
const catchAsync = require('../middleware/catchAsync');
const AppError = require('../errors/AppError');
const BadRequestError = require('../errors/BadRequestError');
const UnauthorizedError = require('../errors/UnauthorizedError');
const { generateToken } = require('../middleware/auth');
const authService = require('../services/auth.service');

// Register user
exports.register = catchAsync(async (req, res, next) => {
  const { name, email, password, location } = req.body;
  let user;
  try {
    user = await authService.register({ name, email, password, location });
  } catch (err) {
    throw new BadRequestError(err.message);
  }
  const token = generateToken(user._id);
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
  const { email, password } = req.body;
  let user;
  try {
    user = await authService.login({ email, password });
  } catch (err) {
    throw new UnauthorizedError(err.message);
  }
  const token = generateToken(user._id);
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
  const user = await authService.getMe(req.user._id);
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
  let user;
  try {
    user = await authService.activateInvitation({ token, password });
  } catch (err) {
    throw new BadRequestError(err.message);
  }
  res.status(200).json({ message: 'Mot de passe défini avec succès. Vous pouvez maintenant vous connecter.' });
}); 