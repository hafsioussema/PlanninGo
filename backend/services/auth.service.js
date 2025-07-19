const User = require('../models/User');
const bcrypt = require('bcryptjs');
const BadRequestError = require('../errors/BadRequestError');
const DataDuplicationError = require('../errors/DataDuplicationError');
const NotFoundError = require('../errors/NotFoundError');
const UnauthorizedError = require('../errors/UnauthorizedError');

async function register({ name, email, password, location }) {
  if (!name || !email || !password) {
    throw new BadRequestError('Nom, email et mot de passe sont obligatoires');
  }
  const existingUser = await User.findOne({ email });
  if (existingUser) {
    throw new DataDuplicationError('Un utilisateur avec cet email existe déjà');
  }
  const salt = await bcrypt.genSalt(10);
  const hashedPassword = await bcrypt.hash(password, salt);
  const userData = {
    name,
    email,
    password: hashedPassword,
    role: 'user'
  };
  if (location) {
    userData.location = location;
  }
  const user = await User.create(userData);
  return user;
}

async function login({ email, password }) {
  if (!email || !password) {
    throw new BadRequestError('Email et mot de passe sont obligatoires');
  }
  const user = await User.findOne({ email }).select('+password');
  if (!user) {
    throw new UnauthorizedError('Email incorrect');
  }
  const isPasswordValid = await bcrypt.compare(password, user.password);
  if (!isPasswordValid) {
    throw new BadRequestError('Mot de passe incorrect');
  }
  return user;
}

async function getMe(userId) {
  return User.findById(userId)
    .populate('preferences')
    .populate('availability');
}

async function activateInvitation({ token, password }) {
  if (!token || !password) {
    throw new BadRequestError('Token et mot de passe sont obligatoires');
  }
  const user = await User.findOne({ invitationToken: token });
  if (!user) {
    throw new NotFoundError('Lien d\'invitation invalide ou expiré');
  }
  const salt = await bcrypt.genSalt(10);
  const hashedPassword = await bcrypt.hash(password, salt);
  user.password = hashedPassword;
  user.invitationToken = null;
  await user.save();
  return user;
}

module.exports = { register, login, getMe, activateInvitation }; 