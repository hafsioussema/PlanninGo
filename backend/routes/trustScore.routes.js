const express = require('express');
const router = express.Router();
const auth = require('../middleware/auth');
const trustScoreController = require('../controllers/trustScore.controller');

// Endpoints non paramétrés (doivent être définis avant les routes avec :userId)
// Obtenir les statistiques globales des trust scores
router.get('/stats/global', auth.protect, trustScoreController.getTrustScoreStats);

// Mettre à jour les statistiques après un événement
router.post('/event/update-stats', auth.protect, trustScoreController.updateEventStats);

// Routes paramétrées par utilisateur
// Obtenir le trust score d'un utilisateur
router.get('/:userId', auth.protect, trustScoreController.getTrustScore);

// Recalculer le trust score d'un utilisateur
router.post('/:userId/recalculate', auth.protect, trustScoreController.recalculateTrustScore);

// Ajouter un avis positif
router.post('/:userId/review', auth.protect, trustScoreController.addPositiveReview);

// Signaler un utilisateur
router.post('/:userId/report', auth.protect, trustScoreController.reportUser);

// Vérifier si un utilisateur peut créer un événement
router.get('/:userId/can-create-event', auth.protect, trustScoreController.checkEventCreationPermission);

// Mettre à jour les facteurs du trust score
router.put('/:userId/factors', auth.protect, trustScoreController.updateTrustScoreFactors);

// Obtenir l'historique du trust score
router.get('/:userId/history', auth.protect, trustScoreController.getTrustScoreHistory);

// Obtenir le niveau de confiance d'un utilisateur
router.get('/:userId/level', auth.protect, trustScoreController.getTrustLevel);

// Obtenir des recommandations pour améliorer le trust score
router.get('/:userId/recommendations', auth.protect, trustScoreController.getTrustScoreRecommendations);

// Obtenir les permissions basées sur le trust score
router.get('/:userId/permissions', auth.protect, trustScoreController.getTrustScorePermissions);

module.exports = router;
