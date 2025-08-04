const express = require('express');
const router = express.Router();
const faceRecognitionController = require('../controllers/faceRecognition.controller');
const auth = require('../middleware/auth');

// Route pour enregistrer un nouveau visage
router.post('/register', auth, faceRecognitionController.registerFace.bind(faceRecognitionController));

// Route pour vérifier un visage
router.post('/verify', faceRecognitionController.verifyFace.bind(faceRecognitionController));

module.exports = router;
