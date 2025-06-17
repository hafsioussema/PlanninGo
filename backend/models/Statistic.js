const mongoose = require('mongoose');

const statisticSchema = new mongoose.Schema({
  type: String,
  value: Number
});

module.exports = mongoose.model('Statistic', statisticSchema); 