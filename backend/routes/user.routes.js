const express = require('express');
const router = express.Router();
const User = require('../models/User');
const Preference = require('../models/Preference');
const Availability = require('../models/Availability');
const userService = require('../services/user.service');
const userController = require('../controllers/user.controller');
const { protect, restrictToAdmin } = require('../middleware/auth');
const multer = require('multer');
const path = require('path');

// Route protégée : tous les utilisateurs authentifiés peuvent voir tous les utilisateurs
router.get('/', protect, userController.getAllUsers);

// Route pour créer un admin avec invitation
router.post('/admins', protect, restrictToAdmin, userController.createAdmin);

router.post('/', userController.createUser);

// Route pour récupérer le profil de l'utilisateur connecté
router.get('/me', protect, userController.getMe);
router.patch('/me', protect, userController.updateMe);

const storage = multer.diskStorage({
  destination: function (req, file, cb) {
    cb(null, path.join(__dirname, '../uploads'));
  },
  filename: function (req, file, cb) {
    const ext = path.extname(file.originalname);
    cb(null, req.user._id + '_' + Date.now() + ext);
  }
});
const upload = multer({ storage });

router.patch('/me/photo', protect, upload.single('photo'), userController.updatePhoto);

// Recherche d'utilisateurs par nom ou email (hors soi-même)
router.get('/search', protect, userController.searchUsers);
// Suggestions d'utilisateurs avec centres d'intérêt communs
router.get('/suggestions', protect, userController.suggestUsers);

// Routes for specific user by ID
router.get('/:id', userController.getUserById);
router.put('/:id', userController.updateUser);
router.delete('/:id', userController.deleteUser);

// Routes pour les profils publics (accessibles sans authentification)
router.get('/:userId/profile', userController.getPublicProfile);
router.get('/:userId/stats', userController.getUserStats);

router.patch('/me/password', protect, userController.changePassword);

// Routes pour l'onboarding et les préférences
router.patch('/me/preferences', protect, userController.updatePreferences);
router.patch('/me/onboarding', protect, userController.markOnboardingComplete);

// Favoris : ajouter, retirer, lister
router.post('/me/favorites/add', protect, userController.addFavorite);
router.post('/me/favorites/remove', protect, userController.removeFavorite);
router.get('/me/favorites', protect, userController.getFavorites);

module.exports = router; 