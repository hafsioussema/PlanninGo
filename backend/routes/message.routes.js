const express = require('express');
const router = express.Router();
const messageController = require('../controllers/message.controller');

// Récupérer tous les messages
router.get('/', messageController.getAllMessages);

// Créer un message
router.post('/', messageController.createMessage);

module.exports = router; 