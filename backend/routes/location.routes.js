const express = require('express');
const router = express.Router();
const locationController = require('../controllers/location.controller');

router.get('/near', locationController.getUsersNear);

module.exports = router; 