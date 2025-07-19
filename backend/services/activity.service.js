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

module.exports = { createActivity, getAllActivities, updateActivity, deleteActivity }; 