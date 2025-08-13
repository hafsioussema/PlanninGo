const reportService = require('../services/report.service');

exports.createReport = async (req, res, next) => {
  try {
    const { reason, targetUser, reportedContent } = req.body;
    if (!reason || !targetUser) {
      return res.status(400).json({ error: 'Champs obligatoires manquants' });
    }
    const reporter = req.user?._id;
    // Si le signalement cible un événement, on vérifie uniquement que l'événement existe
    if (reportedContent && reportedContent !== 'user') {
      const Activity = require('../models/Activity');
      const exists = await Activity.exists({ _id: reportedContent });
      if (!exists) {
        return res.status(404).json({ error: 'Événement introuvable' });
      }
    }
    // Empêcher les doublons: un seul signalement par couple (reporter,targetUser) si reportedContent='user'
    const Report = require('../models/Report');
    try {
      const report = await reportService.createReport({ reason, reporter, targetUser, reportedContent });
      res.status(201).json({ message: 'Signalement créé', report });
    } catch (err) {
      if (err && err.code === 11000) {
        return res.status(409).json({ error: 'Vous avez déjà signalé cet utilisateur/contenu' });
      }
      throw err;
    }
  } catch (err) {
    next(err);
  }
};

exports.getAllReports = async (req, res, next) => {
  try {
    const reports = await reportService.getAllReports();
    res.json(reports);
  } catch (err) {
    next(err);
  }
}; 

// Admin: approuver un signalement
exports.approveReport = async (req, res, next) => {
  try {
    const reportId = req.params.id;
    const { decisionReason } = req.body;
    const result = await reportService.reviewReport({
      reportId,
      reviewerId: req.user._id,
      decision: 'approved',
      decisionReason
    });
    res.json({ message: 'Signalement approuvé', result });
  } catch (err) {
    next(err);
  }
};

// Admin: rejeter un signalement
exports.rejectReport = async (req, res, next) => {
  try {
    const reportId = req.params.id;
    const { decisionReason } = req.body;
    const result = await reportService.reviewReport({
      reportId,
      reviewerId: req.user._id,
      decision: 'rejected',
      decisionReason
    });
    res.json({ message: 'Signalement rejeté', result });
  } catch (err) {
    next(err);
  }
};