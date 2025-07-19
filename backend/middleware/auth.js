const jwt = require('jsonwebtoken');
const User = require('../models/User');
const AppError = require('../errors/AppError');
const catchAsync = require('./catchAsync');
const { generateToken } = require('../utils/jwt');

const JWT_SECRET = process.env.JWT_SECRET || 'your-secret-key';

exports.protect = catchAsync(async (req, res, next) => {
  // 1) Getting token and check if it exists
  let token;
  if (req.headers.authorization && req.headers.authorization.startsWith('Bearer')) {
    token = req.headers.authorization.split(' ')[1];
  }

  if (!token) {
    return next(new AppError('Vous n\'êtes pas connecté. Veuillez vous connecter pour accéder à cette ressource.', 401));
  }

  // 2) Verify token
  const decoded = jwt.verify(token, JWT_SECRET);

  // 3) Check if user still exists
  const currentUser = await User.findById(decoded.id);
  if (!currentUser) {
    return next(new AppError('L\'utilisateur associé à ce token n\'existe plus.', 401));
  }

  // 4) Grant access to protected route
  req.user = currentUser;
  next();
});

// exports.generateToken = (id) => {
//   return jwt.sign({ id }, JWT_SECRET, {
//     expiresIn: '30d',
//   });
// };

exports.restrictToAdmin = (req, res, next) => {
  if (!req.user || req.user.role !== 'admin') {
    return next(new AppError('Accès réservé aux administrateurs.', 403));
  }
  next();
};

exports.restrictTo = (...roles) => {
  return (req, res, next) => {
    if (!req.user || !roles.includes(req.user.role)) {
      return next(new AppError('Accès refusé. Rôle insuffisant.', 403));
    }
    next();
  };
}; 