const mongoose = require('mongoose');

const administratorSchema = new mongoose.Schema({
  name: String,
  email: { type: String, unique: true }
});

module.exports = mongoose.model('Administrator', administratorSchema); 