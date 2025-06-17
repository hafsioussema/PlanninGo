const Statistic = require('../models/Statistic');

async function createStatistic(data) {
  const stat = new Statistic(data);
  await stat.save();
  return stat;
}

async function getAllStatistics() {
  return Statistic.find();
}

module.exports = { createStatistic, getAllStatistics }; 