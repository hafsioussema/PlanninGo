const Report = require('../models/Report');

async function createReport(data) {
  const report = new Report(data);
  await report.save();
  return report;
}

async function getAllReports() {
  return Report.find().populate('user');
}

module.exports = { createReport, getAllReports }; 