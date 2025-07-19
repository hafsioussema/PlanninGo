const express = require('express');
const router = express.Router();
const statisticController = require('../controllers/statistic.controller');

// Récupérer toutes les statistiques
router.get('/', statisticController.getAllStatistics);

// Récupérer les statistiques dynamiques
router.get('/summary', statisticController.getSummaryStatistics);

// Créer une statistique
router.post('/', statisticController.createStatistic);

// Récupérer l'évolution des événements par mois
router.get('/events-evolution', statisticController.getEventsEvolution);

module.exports = router; 