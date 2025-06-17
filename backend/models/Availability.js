const mongoose = require('mongoose');
const availabilitySchema = new mongoose.Schema({
  name: { type: String, required: true, unique: true }
});
module.exports = mongoose.model('Availability', availabilitySchema); 