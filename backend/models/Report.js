const mongoose = require('mongoose');

const reportSchema = new mongoose.Schema({
  reason: String,
  date: Date,
  user: { type: mongoose.Schema.Types.ObjectId, ref: 'User' },
  reportedContent: String
});

module.exports = mongoose.model('Report', reportSchema); 