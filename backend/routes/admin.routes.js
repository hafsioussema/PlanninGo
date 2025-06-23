const express = require('express');
const router = express.Router();
const administratorController = require('../controllers/administrator.controller');
const { protect, restrictToAdmin } = require('../middleware/auth');

// Récupérer tous les administrateurs
router.get('/', protect, restrictToAdmin, administratorController.getAllAdministrators);

// Créer un administrateur (protégé)
router.post('/', protect, restrictToAdmin, administratorController.createAdministrator);

module.exports = router; 