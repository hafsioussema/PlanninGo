const express = require('express');
const router = express.Router();
const friendshipController = require('../controllers/friendship.controller');
const { protect } = require('../middleware/auth');

// Envoyer une invitation d'amitié
router.post('/invite', protect, friendshipController.invite);

// Répondre à une invitation (accepter/refuser)
router.post('/respond', protect, friendshipController.respond);

// Lister mes amis
router.get('/', protect, friendshipController.listFriends);

// Lister mes invitations reçues et envoyées
router.get('/requests', protect, friendshipController.listRequests);

module.exports = router; 