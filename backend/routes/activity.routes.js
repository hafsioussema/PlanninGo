const express = require('express');
const router = express.Router();
const activityController = require('../controllers/activity.controller');
const multer = require('multer');
const path = require('path');
const auth = require('../middleware/auth');
const trustScoreMiddleware = require('../middleware/trustScore');

// Configuration de multer pour stocker les images dans /uploads
const storage = multer.diskStorage({
  destination: function (req, file, cb) {
    cb(null, path.join(__dirname, '../uploads'));
  },
  filename: function (req, file, cb) {
    const uniqueSuffix = Date.now() + '-' + Math.round(Math.random() * 1E9);
    cb(null, file.fieldname + '-' + uniqueSuffix + path.extname(file.originalname));
  }
});
const upload = multer({ storage: storage });

// Récupérer toutes les activités
router.get('/', activityController.getAllActivities);

// Créer une activité avec upload d'images
router.post('/', 
  auth.protect,
  trustScoreMiddleware.checkEventCreationLimit,
  upload.fields([
    { name: 'thumbnail', maxCount: 1 },
    { name: 'images', maxCount: 10 }
  ]), 
  activityController.createActivity
);

// Modifier une activité avec upload d'images
router.patch('/:id', 
  auth.protect,
  upload.fields([
    { name: 'thumbnail', maxCount: 1 },
    { name: 'images', maxCount: 10 }
  ]), 
  activityController.updateActivity
);

// Supprimer une activité
router.delete('/:id', auth.protect, activityController.deleteActivity);

router.patch('/:id/join', auth.protect, activityController.joinActivity);
router.patch('/:id/accept', auth.protect, activityController.acceptParticipant);
router.patch('/:id/reject', auth.protect, activityController.rejectParticipant);

// Suggestions d'activités personnalisées
router.get('/suggestions', auth.protect, activityController.getSuggestedActivities);

// Ratings: participants can rate after event completed
router.post('/:id/ratings', auth.protect, activityController.rateActivity);
router.get('/:id/ratings', auth.protect, activityController.getRatings);

// Feedback: participants or creator can post feedback with images after event
router.post('/:id/feedback', auth.protect, upload.fields([{ name: 'images', maxCount: 10 }]), activityController.addFeedback);
router.get('/:id/feedback', auth.protect, activityController.getFeedback);

module.exports = router;
