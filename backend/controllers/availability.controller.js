const availabilityService = require('../services/availability.service');

exports.createAvailability = async (req, res, next) => {
  try {
    const { name } = req.body;
    if (!name) {
      return res.status(400).json({ error: 'Le nom est obligatoire' });
    }
    const avail = await availabilityService.createAvailability({ name });
    res.status(201).json({ message: 'Disponibilité créée', avail });
  } catch (err) {
    next(err);
  }
};

exports.getAllAvailability = async (req, res, next) => {
  try {
    const avails = await availabilityService.getAllAvailability();
    res.json(avails);
  } catch (err) {
    next(err);
  }
}; 