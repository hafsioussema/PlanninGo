const express = require('express');
const router = express.Router();
const messageController = require('../controllers/message.controller');
const { protect } = require('../middleware/auth');

// Toutes les routes nécessitent une authentification
router.use(protect);

// Créer un nouveau message
router.post('/', messageController.createMessage);

// Obtenir les messages d'une activité
router.get('/activity/:activityId', messageController.getMessagesByActivity);

// Obtenir le nombre de messages non lus d'une activité
router.get('/activity/:activityId/unread', messageController.getUnreadCount);

// Marquer tous les messages d'une activité comme lus
router.post('/activity/:activityId/read', messageController.markAllAsRead);

// Obtenir les activités avec des messages non lus
router.get('/unread-activities', messageController.getActivitiesWithUnreadMessages);

// Obtenir le dernier message d'une activité
router.get('/activity/:activityId/last', messageController.getLastMessage);

// Modifier un message
router.put('/:messageId', messageController.updateMessage);

// Supprimer un message
router.delete('/:messageId', messageController.deleteMessage);

module.exports = router; 