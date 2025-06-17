const express = require('express');
const router = express.Router();
const administratorController = require('../controllers/administrator.controller');

// Récupérer tous les administrateurs
router.get('/', administratorController.getAllAdministrators);

// Créer un administrateur
router.post('/', administratorController.createAdministrator);

module.exports = router; 