const Report = require('../models/Report');
const TrustScoreService = require('./trustScore.service');
const User = require('../models/User');

async function createReport(data) {
  const report = new Report({ ...data, status: 'pending' });
  await report.save();
  return report;
}

async function getAllReports() {
  return Report.find()
    .populate('reporter', 'name email')
    .populate('targetUser', 'name email trustScore');
}

async function reviewReport({ reportId, reviewerId, decision, decisionReason }) {
  const report = await Report.findById(reportId).populate('targetUser');
  if (!report) throw new Error('Report not found');

  report.status = decision === 'approved' ? 'approved' : 'rejected';
  report.reviewer = reviewerId;
  report.reviewedAt = new Date();
  report.decisionReason = decisionReason || null;
  await report.save();

  if (report.status === 'approved') {
    // Incrémenter le compteur de reports et recalculer le score
    const target = await User.findById(report.targetUser._id);
    if (target) {
      target.trustScore.factors.reportCount += 1;
      await target.save();
      await TrustScoreService.calculateTrustScore(target._id);
    }
  }

  return report;
}

module.exports = { createReport, getAllReports, reviewReport };