const preferenceService = require('../services/preference.service');

exports.createPreference = async (req, res, next) => {
  try {
    const { name } = req.body;
    if (!name) {
      return res.status(400).json({ error: 'Le nom est obligatoire' });
    }
    const pref = await preferenceService.createPreference({ name });
    res.status(201).json({ message: 'Préférence créée', pref });
  } catch (err) {
    next(err);
  }
};

exports.getAllPreferences = async (req, res, next) => {
  try {
    const prefs = await preferenceService.getAllPreferences();
    res.json(prefs);
  } catch (err) {
    next(err);
  }
}; 