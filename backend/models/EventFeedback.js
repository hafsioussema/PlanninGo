const mongoose = require('mongoose');

const eventFeedbackSchema = new mongoose.Schema({
  activity: { type: mongoose.Schema.Types.ObjectId, ref: 'Activity', required: true },
  user: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  text: { type: String, default: '' },
  images: [{ type: String }],
}, { timestamps: true });

module.exports = mongoose.model('EventFeedback', eventFeedbackSchema);

