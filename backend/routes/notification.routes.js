const express = require('express');
const router = express.Router();
const notificationController = require('../controllers/notification.controller');

// Récupérer toutes les notifications
router.get('/', notificationController.getAllNotifications);

// Créer une notification
router.post('/', notificationController.createNotification);

module.exports = router; 