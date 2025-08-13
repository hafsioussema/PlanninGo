const mongoose = require('mongoose');

const reviewSchema = new mongoose.Schema({
  reviewer: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  targetUser: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  type: { type: String, enum: ['positive'], default: 'positive' },
  comment: { type: String },
  createdAt: { type: Date, default: Date.now },
});

// Un avis unique par couple (reviewer, targetUser)
reviewSchema.index({ reviewer: 1, targetUser: 1 }, { unique: true });

module.exports = mongoose.model('Review', reviewSchema);

