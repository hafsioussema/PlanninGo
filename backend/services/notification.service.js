const Notification = require('../models/Notification');

async function createNotification(data) {
  const notification = new Notification(data);
  await notification.save();
  return notification;
}

async function getAllNotifications() {
  return Notification.find().populate('recipient');
}

module.exports = { createNotification, getAllNotifications }; 