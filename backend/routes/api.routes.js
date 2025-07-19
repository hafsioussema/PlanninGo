const express = require('express');
const router = express.Router();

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

module.exports = router; 