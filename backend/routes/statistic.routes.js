const express = require('express');
const router = express.Router();
const statisticController = require('../controllers/statistic.controller');

// Récupérer toutes les statistiques
router.get('/', statisticController.getAllStatistics);

// Créer une statistique
router.post('/', statisticController.createStatistic);

module.exports = router; 