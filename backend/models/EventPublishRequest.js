const mongoose = require('mongoose');

const eventPublishRequestSchema = new mongoose.Schema({
  creator: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  payload: { type: Object, required: true },
  files: {
    thumbnail: { type: String, default: null },
    images: [{ type: String }]
  },
  status: { type: String, enum: ['pending', 'approved', 'rejected'], default: 'pending' },
  reviewer: { type: mongoose.Schema.Types.ObjectId, ref: 'User' },
  reviewedAt: { type: Date },
  decisionReason: { type: String },
  createdActivity: { type: mongoose.Schema.Types.ObjectId, ref: 'Activity' }
}, { timestamps: true });

module.exports = mongoose.model('EventPublishRequest', eventPublishRequestSchema);

