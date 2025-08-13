const mongoose = require('mongoose');

const eventRatingSchema = new mongoose.Schema({
  activity: { type: mongoose.Schema.Types.ObjectId, ref: 'Activity', required: true },
  user: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  rating: { type: Number, min: 1, max: 5, required: true },
  comment: { type: String, default: '' },
}, { timestamps: true });

eventRatingSchema.index({ activity: 1, user: 1 }, { unique: true });

module.exports = mongoose.model('EventRating', eventRatingSchema);

