const Activity = require('../models/Activity');

async function createActivity(data) {
  const activity = new Activity(data);
  await activity.save();
  return activity;
}

async function getAllActivities() {
  return Activity.find().populate('creator').populate('participants').populate('messages');
}

module.exports = { createActivity, getAllActivities }; 