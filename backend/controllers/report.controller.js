const reportService = require('../services/report.service');

exports.createReport = async (req, res, next) => {
  try {
    const { reason, date, user, reportedContent } = req.body;
    if (!reason || !date || !user || !reportedContent) {
      return res.status(400).json({ error: 'Champs obligatoires manquants' });
    }
    const report = await reportService.createReport({ reason, date, user, reportedContent });
    res.status(201).json({ message: 'Signalement créé', report });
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