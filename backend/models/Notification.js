const mongoose = require('mongoose');

const notificationSchema = new mongoose.Schema({
  content: String,
  sendDate: Date,
  recipient: { type: mongoose.Schema.Types.ObjectId, ref: 'User' }
});

module.exports = mongoose.model('Notification', notificationSchema); 