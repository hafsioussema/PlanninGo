const mongoose = require('mongoose');

const activitySchema = new mongoose.Schema({
  title: { type: String, required: true },
  description: { type: String, required: true },
  category: { type: String, required: true },
  date: { type: Date, required: true },
  timeZone: { type: String, default: 'UTC' },
  registrationEndDate: { type: Date },
  repeat: {
    enabled: { type: Boolean, default: false },
    days: [{ type: String, enum: ['S', 'M', 'T', 'W', 'T', 'F', 'S'] }]
  },
  city: { type: String },
  address: { type: String },
  location: {
    type: { type: String, enum: ['Point'], default: 'Point' },
    coordinates: { type: [Number], default: [0, 0] } // [longitude, latitude]
  },
  showAddress: { type: Boolean, default: false },
  price: { type: Number, default: 0 },
  currency: { type: String, default: 'TND' },
  eventType: { type: String, enum: ['private', 'public'], default: 'public' },
  thumbnail: { type: String }, // URL ou chemin de l'image principale
  images: [{ type: String }], // URLs ou chemins des images supplémentaires
  creator: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  participants: [{ type: mongoose.Schema.Types.ObjectId, ref: 'User' }],
  pendingParticipants: [{ type: mongoose.Schema.Types.ObjectId, ref: 'User' }],
  messages: [{ type: mongoose.Schema.Types.ObjectId, ref: 'Message' }],
  requests: [{
    user: { type: mongoose.Schema.Types.ObjectId, ref: 'User' },
    status: { type: String, enum: ['pending', 'accepted', 'rejected'], default: 'pending' },
    date: { type: Date, default: Date.now }
  }],
  status: { type: String, enum: ['active', 'cancelled', 'completed'], default: 'active' },
}, { timestamps: true });

activitySchema.index({ location: '2dsphere' });

module.exports = mongoose.model('Activity', activitySchema); 