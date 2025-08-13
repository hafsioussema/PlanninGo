const mongoose = require('mongoose');

const userSchema = new mongoose.Schema({
  name: String,
  email: { type: String, unique: true },
  password: { type: String, select: false },
  location: {
    type: {
      type: String,
      enum: ['Point'],
      required: true
    },
    coordinates: {
      type: [Number],
      required: true
    }
  },
  trustScore: { 
    value: { type: Number, default: 50 }, // Score de base de 50/100
    lastUpdated: { type: Date, default: Date.now },
    factors: {
      eventSuccessRate: { type: Number, default: 0 }, // Taux de succès des événements
      participationRate: { type: Number, default: 0 }, // Taux de participation
      reportCount: { type: Number, default: 0 }, // Nombre de signalements reçus
      positiveReviews: { type: Number, default: 0 }, // Nombre d'avis positifs
      eventCount: { type: Number, default: 0 } // Nombre total d'événements créés
    }
  },
  preferences: [{ type: mongoose.Schema.Types.ObjectId, ref: 'Preference' }],
  availability: [{ type: mongoose.Schema.Types.ObjectId, ref: 'Availability' }],
  role: { type: String, enum: ['user', 'admin', 'superadmin'], default: 'user' },
  invitationToken: { type: String, default: null },
  photo: { type: String, default: null },
  onboardingCompleted: { type: Boolean, default: false },
  favorites: [{ type: mongoose.Schema.Types.ObjectId, ref: 'Activity' }],
});

// Create a 2dsphere index for geospatial queries
userSchema.index({ location: '2dsphere' });

module.exports = mongoose.model('User', userSchema);
