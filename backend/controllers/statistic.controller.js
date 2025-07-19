const statisticService = require('../services/statistic.service');
const User = require('../models/User');
const Activity = require('../models/Activity');
const Report = require('../models/Report');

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

// Nouveau endpoint dynamique
exports.getSummaryStatistics = async (req, res, next) => {
  try {
    const users = await User.countDocuments();
    const events = await Activity.countDocuments();
    const reports = await Report.countDocuments();
    // Répartition des événements par catégorie
    const eventsByCategoryAgg = await Activity.aggregate([
      { $group: { _id: '$category', count: { $sum: 1 } } }
    ]);
    const eventsByCategory = {};
    eventsByCategoryAgg.forEach(e => {
      eventsByCategory[e._id || 'Other'] = e.count;
    });
    res.json({ users, events, reports, eventsByCategory });
  } catch (err) {
    next(err);
  }
};

// Endpoint évolution événements par mois
exports.getEventsEvolution = async (req, res, next) => {
  try {
    const now = new Date();
    const months = [];
    for (let i = 11; i >= 0; i--) {
      const d = new Date(now.getFullYear(), now.getMonth() - i, 1);
      months.push({
        year: d.getFullYear(),
        month: d.getMonth() + 1,
        label: `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}`
      });
    }
    const agg = await require('../models/Activity').aggregate([
      {
        $match: {
          date: { $gte: new Date(months[0].year, months[0].month - 1, 1) }
        }
      },
      {
        $group: {
          _id: { year: { $year: "$date" }, month: { $month: "$date" } },
          count: { $sum: 1 }
        }
      }
    ]);
    const result = months.map(m => {
      const found = agg.find(a => a._id.year === m.year && a._id.month === m.month);
      return { month: m.label, count: found ? found.count : 0 };
    });
    res.json(result);
  } catch (err) {
    next(err);
  }
}; 