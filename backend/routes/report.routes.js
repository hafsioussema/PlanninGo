const express = require('express');
const router = express.Router();
const reportController = require('../controllers/report.controller');
const auth = require('../middleware/auth');

// Récupérer tous les signalements (admin)
router.get('/', auth.protect, auth.restrictTo('admin', 'superadmin'), reportController.getAllReports);

// Créer un signalement (utilisateur authentifié)
router.post('/', auth.protect, reportController.createReport);

// Modérer un signalement (admin)
router.post('/:id/approve', auth.protect, auth.restrictTo('admin', 'superadmin'), reportController.approveReport);
router.post('/:id/reject', auth.protect, auth.restrictTo('admin', 'superadmin'), reportController.rejectReport);

module.exports = router; 