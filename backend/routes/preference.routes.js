const express = require('express');
const router = express.Router();
const preferenceController = require('../controllers/preference.controller');

router.get('/', preferenceController.getAllPreferences);
router.post('/', preferenceController.createPreference);

module.exports = router; 