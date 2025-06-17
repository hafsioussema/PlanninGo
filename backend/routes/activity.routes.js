const express = require('express');
const router = express.Router();
const activityController = require('../controllers/activity.controller');

// Récupérer toutes les activités
router.get('/', activityController.getAllActivities);

// Créer une activité
router.post('/', activityController.createActivity);

module.exports = router; 