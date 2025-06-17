const express = require('express');
const router = express.Router();
const reportController = require('../controllers/report.controller');

// Récupérer tous les signalements
router.get('/', reportController.getAllReports);

// Créer un signalement
router.post('/', reportController.createReport);

module.exports = router; 