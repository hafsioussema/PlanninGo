const express = require('express');
const router = express.Router();
const newsFeedController = require('../controllers/newsfeed.controller');

// Récupérer le flux d'actualités
router.get('/', newsFeedController.getAllNewsFeeds);
router.post('/', newsFeedController.createNewsFeed);

module.exports = router; 