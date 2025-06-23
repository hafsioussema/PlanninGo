const express = require('express');
const router = express.Router();
const authController = require('../controllers/auth.controller');
const { protect } = require('../middleware/auth');

// Routes publiques
router.post('/register', authController.register);
router.post('/login', authController.login);

// Routes protégées
router.get('/me', protect, authController.getMe);
router.post('/logout', protect, authController.logout);

// Route d'activation d'invitation
router.post('/invitation', authController.activateInvitation);

module.exports = router; 