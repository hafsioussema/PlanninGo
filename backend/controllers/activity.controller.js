const activityService = require('../services/activity.service');
const notificationService = require('../services/notification.service');
const trustScoreService = require('../services/trustScore.service');
const Activity = require('../models/Activity');
const EventRating = require('../models/EventRating');

exports.createActivity = async (req, res, next) => {
  try {
    // La vérification du trust score est maintenant gérée par le middleware.
    // Si le middleware a bloqué pour score bas, on peut avoir une option pour créer une demande d'approbation.
    // Champs texte/numérique
    const {
      title, description, category, date, timeZone, registrationEndDate,
      repeat, city, address, showAddress, price, currency, eventType,
      creator, participants, messages, status
    } = req.body;

    // Champs obligatoires
    if (!title || !description || !category || !date || !creator) {
      return res.status(400).json({ error: 'Champs obligatoires manquants' });
    }

    // Gestion des fichiers uploadés
    let thumbnail = undefined;
    let images = [];
    if (req.files) {
      if (req.files.thumbnail && req.files.thumbnail[0]) {
        thumbnail = req.files.thumbnail[0].filename;
      }
      if (req.files.images) {
        images = req.files.images.map(file => file.filename);
      }
    }

    // Gestion de la localisation (optionnelle)
    let location = undefined;
    if (req.body.longitude && req.body.latitude) {
      location = {
        type: 'Point',
        coordinates: [parseFloat(req.body.longitude), parseFloat(req.body.latitude)]
      };
    }

    // Gestion de la répétition (optionnelle)
    let repeatObj = { enabled: false, days: [] };
    if (repeat) {
      try {
        repeatObj = typeof repeat === 'string' ? JSON.parse(repeat) : repeat;
      } catch (e) {}
    }

    const activityData = {
      title,
      description,
      category,
      date,
      timeZone,
      registrationEndDate,
      repeat: repeatObj,
      city,
      address,
      location,
      showAddress,
      price,
      currency,
      eventType,
      thumbnail,
      images,
      creator,
      participants,
      messages,
      status
    };

    // Si une demande d'approbation est souhaitée (score bas), le middleware aura déjà renvoyé 403.
    // Ici, nous créons l'activité normalement.
    const activity = await activityService.createActivity(activityData);
    res.status(201).json({ message: 'Activité créée', activity });
  } catch (err) {
    next(err);
  }
};

exports.getAllActivities = async (req, res, next) => {
  try {
    const activities = await activityService.getAllActivities();
    res.json(activities);
  } catch (err) {
    next(err);
  }
};

exports.updateActivity = async (req, res, next) => {
  try {
    const id = req.params.id;
    // Read current activity to detect transitions (e.g., to completed)
    const existingActivity = await Activity.findById(id);
    const {
      title, description, category, date, timeZone, registrationEndDate,
      repeat, city, address, showAddress, price, currency, eventType,
      creator, participants, messages, status
    } = req.body;

    // Gestion des fichiers uploadés
    let thumbnail = undefined;
    let images = [];
    if (req.files) {
      if (req.files.thumbnail && req.files.thumbnail[0]) {
        thumbnail = req.files.thumbnail[0].filename;
      }
      if (req.files.images) {
        images = req.files.images.map(file => file.filename);
      }
    }

    // Gestion de la localisation (optionnelle)
    let location = undefined;
    if (req.body.longitude && req.body.latitude) {
      location = {
        type: 'Point',
        coordinates: [parseFloat(req.body.longitude), parseFloat(req.body.latitude)]
      };
    }

    // Gestion de la répétition (optionnelle)
    let repeatObj = { enabled: false, days: [] };
    if (repeat) {
      try {
        repeatObj = typeof repeat === 'string' ? JSON.parse(repeat) : repeat;
      } catch (e) {}
    }

    const updateData = {
      title,
      description,
      category,
      date,
      timeZone,
      registrationEndDate,
      repeat: repeatObj,
      city,
      address,
      location,
      showAddress,
      price,
      currency,
      eventType,
      creator,
      participants,
      messages,
      status
    };
    // Nettoyage : ne garde que les champs définis
    Object.keys(updateData).forEach(key => {
      if (updateData[key] === undefined) delete updateData[key];
    });
    if (thumbnail) updateData.thumbnail = thumbnail;
    if (images && images.length > 0) updateData.images = images;

    const updated = await activityService.updateActivity(id, updateData);
    if (!updated) return res.status(404).json({ error: 'Activité non trouvée' });
    // If status transitioned to completed, update trust score stats
    if (
      existingActivity &&
      existingActivity.status !== 'completed' &&
      updated.status === 'completed'
    ) {
      try {
        await trustScoreService.updateEventStats(updated._id);
      } catch (err) {
        console.error('Failed to update trust score stats for event completion:', err);
      }
    }
    res.json({ message: 'Activité modifiée', activity: updated });
  } catch (err) {
    next(err);
  }
};

exports.deleteActivity = async (req, res, next) => {
  try {
    const id = req.params.id;
    const userId = req.user._id;
    
    // Check if activity exists and user is the creator
    const activity = await Activity.findById(id);
    if (!activity) {
      return res.status(404).json({ error: 'Activité non trouvée' });
    }
    
    // Only creator or admin can delete the activity
    if (activity.creator.toString() !== userId.toString() && req.user.role !== 'admin' && req.user.role !== 'superadmin') {
      return res.status(403).json({ error: 'Non autorisé à supprimer cette activité' });
    }
    
    const deleted = await activityService.deleteActivity(id);
    if (!deleted) return res.status(404).json({ error: 'Activité non trouvée' });
    res.status(204).send();
  } catch (err) {
    next(err);
  }
};

exports.joinActivity = async (req, res, next) => {
  try {
    const activityId = req.params.id;
    const userId = req.user._id;
    const activity = await require('../models/Activity').findById(activityId);
    if (!activity) return res.status(404).json({ error: 'Activity not found' });
    if (activity.requests.some(r => r.user.toString() === userId.toString() && r.status === 'pending')) {
      return res.status(400).json({ error: 'Already requested' });
    }
    if (activity.requests.some(r => r.user.toString() === userId.toString() && r.status === 'accepted')) {
      return res.status(400).json({ error: 'Already joined' });
    }
    activity.requests.push({ user: userId, status: 'pending', date: new Date() });
    activity.pendingParticipants.push(userId);
    await activity.save();
    res.json({ message: 'Participation request sent', activity });
  } catch (err) {
    next(err);
  }
};

exports.acceptParticipant = async (req, res, next) => {
  try {
    const activityId = req.params.id;
    const participantId = req.body.userId;
    const userId = req.user._id;
    const activity = await require('../models/Activity').findById(activityId);
    if (!activity) return res.status(404).json({ error: 'Activity not found' });
    if (activity.creator.toString() !== userId.toString()) {
      return res.status(403).json({ error: 'Not authorized' });
    }
    // Update request status
    const reqObj = activity.requests.find(r => r.user.toString() === participantId && r.status === 'pending');
    if (!reqObj) return res.status(404).json({ error: 'Request not found' });
    reqObj.status = 'accepted';
    // Remove from pendingParticipants, add to participants
    const idx = activity.pendingParticipants.findIndex(id => id.toString() === participantId);
    if (idx !== -1) activity.pendingParticipants.splice(idx, 1);
    if (!activity.participants.includes(participantId)) {
      activity.participants.push(participantId);
    }
    await activity.save();
    // Notify the participant
    await notificationService.createNotification({
      content: `Votre demande de participation à l'événement "${activity.title}" a été acceptée.`,
      sendDate: new Date(),
      recipient: participantId
    });
    res.json({ message: 'Participant accepted', activity });
  } catch (err) {
    next(err);
  }
};

exports.rejectParticipant = async (req, res, next) => {
  try {
    const activityId = req.params.id;
    const participantId = req.body.userId;
    const userId = req.user._id;
    const activity = await require('../models/Activity').findById(activityId);
    if (!activity) return res.status(404).json({ error: 'Activity not found' });
    if (activity.creator.toString() !== userId.toString()) {
      return res.status(403).json({ error: 'Not authorized' });
    }
    // Update request status
    const reqObj = activity.requests.find(r => r.user.toString() === participantId && r.status === 'pending');
    if (!reqObj) return res.status(404).json({ error: 'Request not found' });
    reqObj.status = 'rejected';
    // Remove from pendingParticipants
    const idx = activity.pendingParticipants.findIndex(id => id.toString() === participantId);
    if (idx !== -1) activity.pendingParticipants.splice(idx, 1);
    await activity.save();
    res.json({ message: 'Participant rejected', activity });
  } catch (err) {
    next(err);
  }
};

exports.getSuggestedActivities = async (req, res, next) => {
  try {
    const userId = req.user._id;
    const suggestions = await activityService.getSuggestedActivities(userId);
    res.json(suggestions);
  } catch (err) {
    next(err);
  }
};

exports.rateActivity = async (req, res, next) => {
  try {
    const activityId = req.params.id;
    const userId = req.user._id;
    const { rating, comment } = req.body;
    if (typeof rating !== 'number' || rating < 1 || rating > 5) {
      return res.status(400).json({ error: 'Rating must be a number between 1 and 5' });
    }
    const doc = await activityService.rateActivity({ activityId, userId, rating, comment });
    res.status(201).json({ message: 'Rating saved', data: doc });
  } catch (err) {
    if (err && err.code === 11000) {
      return res.status(409).json({ error: 'You have already rated this event' });
    }
    if (err && (err.status === 409 || err.message === 'Already rated')) {
      return res.status(409).json({ error: 'You have already rated this event' });
    }
    if (err && err.message) {
      return res.status(400).json({ error: err.message });
    }
    next(err);
  }
};

exports.getRatings = async (req, res, next) => {
  try {
    const activityId = req.params.id;
    const list = await activityService.getActivityRatings(activityId);
    res.json({ data: list });
  } catch (err) {
    next(err);
  }
};

exports.addFeedback = async (req, res, next) => {
  try {
    const activityId = req.params.id;
    const userId = req.user._id;
    const { text } = req.body;
    const images = (req.files?.images || []).map(f => f.filename);
    const fb = await activityService.addFeedback({ activityId, userId, text, images });
    res.status(201).json({ message: 'Feedback added', data: fb });
  } catch (err) {
    if (err && err.message) return res.status(400).json({ error: err.message });
    next(err);
  }
};

exports.getFeedback = async (req, res, next) => {
  try {
    const activityId = req.params.id;
    const list = await activityService.getFeedback(activityId);
    res.json({ data: list });
  } catch (err) {
    next(err);
  }
};
