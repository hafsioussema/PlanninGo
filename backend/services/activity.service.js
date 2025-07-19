const mongoose = require('mongoose');
const Activity = require('../models/Activity');

async function createActivity(data) {
  // Les champs sont déjà validés et formatés dans le contrôleur
  const activity = new Activity(data);
  await activity.save();
  return activity;
}

async function getAllActivities() {
  return Activity.find()
    .populate('creator')
    .populate('participants')
    .populate('pendingParticipants')
    .populate('messages')
    .populate('requests.user');
}

async function updateActivity(id, data) {
  return Activity.findByIdAndUpdate(id, data, { new: true })
    .populate('creator')
    .populate('participants')
    .populate('pendingParticipants')
    .populate('messages');
}

async function deleteActivity(id) {
  return Activity.findByIdAndDelete(id);
}

async function getSuggestedActivities(userId) {
  const User = require('../models/User');
  const user = await User.findById(userId).populate('preferences');
  
  if (!user || !user.preferences || user.preferences.length === 0) {
    // Si l'utilisateur n'a pas de préférences, retourner des activités récentes
    return Activity.find({ status: 'active' })
      .populate('creator')
      .populate('participants')
      .sort({ createdAt: -1 })
      .limit(10);
  }

  // Récupérer les IDs des préférences de l'utilisateur
  const preferenceIds = user.preferences.map(p => p._id);
  
  // Trouver des activités qui correspondent aux préférences de l'utilisateur
  const suggestedActivities = await Activity.find({
    status: 'active',
    category: { $in: preferenceIds }
  })
  .populate('creator')
  .populate('participants')
  .sort({ date: 1 })
  .limit(10);

  // Si pas assez de suggestions basées sur les préférences, ajouter des activités récentes
  if (suggestedActivities.length < 5) {
    const recentActivities = await Activity.find({
      status: 'active',
      _id: { $nin: suggestedActivities.map(a => a._id) }
    })
    .populate('creator')
    .populate('participants')
    .sort({ createdAt: -1 })
    .limit(10 - suggestedActivities.length);

    suggestedActivities.push(...recentActivities);
  }

  return suggestedActivities;
}

module.exports = { createActivity, getAllActivities, updateActivity, deleteActivity, getSuggestedActivities }; 