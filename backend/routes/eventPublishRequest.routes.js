const express = require('express');
const router = express.Router();
const eventPublishRequestController = require('../controllers/eventPublishRequest.controller');
const auth = require('../middleware/auth');

// Créer une demande d'approbation (utilisateur connecté)
router.post('/', auth.protect, eventPublishRequestController.createRequest);

// Obtenir toutes les demandes (admin seulement)
router.get('/', auth.protect, auth.restrictTo('admin', 'superadmin'), eventPublishRequestController.getAllRequests);

// Obtenir les demandes de l'utilisateur connecté
router.get('/my-requests', auth.protect, eventPublishRequestController.getUserRequests);

// Obtenir une demande par ID
router.get('/:requestId', auth.protect, eventPublishRequestController.getRequestById);

// Approuver une demande (admin seulement)
router.patch('/:requestId/approve', auth.protect, auth.restrictTo('admin', 'superadmin'), eventPublishRequestController.approveRequest);

// Rejeter une demande (admin seulement)
router.patch('/:requestId/reject', auth.protect, auth.restrictTo('admin', 'superadmin'), eventPublishRequestController.rejectRequest);

module.exports = router;

