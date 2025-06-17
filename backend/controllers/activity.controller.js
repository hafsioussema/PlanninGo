const activityService = require('../services/activity.service');

exports.createActivity = async (req, res, next) => {
  try {
    const { title, description, category, date, creator, participants, messages } = req.body;
    if (!title || !description || !category || !date || !creator) {
      return res.status(400).json({ error: 'Champs obligatoires manquants' });
    }
    const activity = await activityService.createActivity({ title, description, category, date, creator, participants, messages });
    res.status(201).json({ message: 'Activité créée', activity });
  } catch (err) {
    next(err);
  }
};

exports.getAllActivities = async (req, res, next) => {
  try {
    const activities = await activityService.getAllActivities();
    res.json(activities);
  } catch (err) {
    next(err);
  }
}; 