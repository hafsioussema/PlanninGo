const express = require('express');
const router = express.Router();
const User = require('../models/User');
const Preference = require('../models/Preference');
const Availability = require('../models/Availability');
const userService = require('../services/user.service');
const userController = require('../controllers/user.controller');
const { protect, restrictToAdmin } = require('../middleware/auth');

// Route protégée : seuls les admins peuvent voir tous les utilisateurs
router.get('/', protect, restrictToAdmin, userController.getAllUsers);

// Route pour créer un admin avec invitation
router.post('/admins', protect, restrictToAdmin, userController.createAdmin);

router.post('/', userController.createUser);

// Route pour récupérer le profil de l'utilisateur connecté
router.get('/me', protect, userController.getMe);

// Routes for specific user by ID
router.get('/:id', userController.getUserById);
router.put('/:id', userController.updateUser);
router.delete('/:id', userController.deleteUser);

module.exports = router; 