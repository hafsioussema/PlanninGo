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
