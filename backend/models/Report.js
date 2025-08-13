const mongoose = require('mongoose');

const reportSchema = new mongoose.Schema({
  reason: { type: String, required: true },
  date: { type: Date, default: Date.now },
  reporter: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  targetUser: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  // reportedContent peut être 'user' ou un ID d'activité (string)
  reportedContent: { type: String, default: 'user' },
  status: { type: String, enum: ['pending', 'approved', 'rejected'], default: 'pending' },
  reviewer: { type: mongoose.Schema.Types.ObjectId, ref: 'User' },
  reviewedAt: { type: Date },
  decisionReason: { type: String }
}, { timestamps: true });

// Empêcher plusieurs signalements identiques par le même reporter contre le même targetUser
reportSchema.index({ reporter: 1, targetUser: 1 }, { unique: true, partialFilterExpression: { reportedContent: 'user' } });
// Permettre un signalement par event (un par reporter/targetUser/eventId)
reportSchema.index({ reporter: 1, targetUser: 1, reportedContent: 1 }, { unique: true });

module.exports = mongoose.model('Report', reportSchema); 