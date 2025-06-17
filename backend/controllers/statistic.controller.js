const statisticService = require('../services/statistic.service');

exports.createStatistic = async (req, res, next) => {
  try {
    const { type, value } = req.body;
    if (!type || typeof value !== 'number') {
      return res.status(400).json({ error: 'Champs obligatoires manquants' });
    }
    const stat = await statisticService.createStatistic({ type, value });
    res.status(201).json({ message: 'Statistique créée', stat });
  } catch (err) {
    next(err);
  }
};

exports.getAllStatistics = async (req, res, next) => {
  try {
    const stats = await statisticService.getAllStatistics();
    res.json(stats);
  } catch (err) {
    next(err);
  }
}; 