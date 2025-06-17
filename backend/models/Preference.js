const mongoose = require('mongoose');
const preferenceSchema = new mongoose.Schema({
  name: { type: String, required: true, unique: true }
});
module.exports = mongoose.model('Preference', preferenceSchema); 