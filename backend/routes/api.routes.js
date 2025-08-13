const express = require('express');
const router = express.Router();
const programController = require('../controllers/program.controller');
const { protect } = require('../middleware/auth');

console.log('programController.generateProgram:', typeof programController.generateProgram);

router.use('/auth', require('./auth.routes'));
router.use('/users', require('./user.routes'));
router.use('/activities', require('./activity.routes'));
router.use('/messages', require('./message.routes'));
router.use('/notifications', require('./notification.routes'));
router.use('/newsfeed', require('./newsfeed.routes'));
router.use('/reports', require('./report.routes'));
router.use('/statistics', require('./statistic.routes'));
router.use('/preferences', require('./preference.routes'));
router.use('/availability', require('./availability.routes'));
router.use('/location', require('./location.routes'));
router.use('/categories', require('./category.routes'));
router.use('/friendships', require('./friendship.routes'));
router.use('/trust-score', require('./trustScore.routes'));
router.use('/event-publish-requests', require('./eventPublishRequest.routes'));

// Génération de programme personnalisé
router.post('/program/generate', protect, programController.generateProgram);

module.exports = router; 