const administratorService = require('../services/administrator.service');

exports.createAdministrator = async (req, res, next) => {
  try {
    const { name, email } = req.body;
    if (!name || !email) {
      return res.status(400).json({ error: 'Nom et email obligatoires' });
    }
    const admin = await administratorService.createAdministrator({ name, email });
    res.status(201).json({ message: 'Administrateur créé', admin });
  } catch (err) {
    next(err);
  }
};

exports.getAllAdministrators = async (req, res, next) => {
  try {
    const admins = await administratorService.getAllAdministrators();
    res.json(admins);
  } catch (err) {
    next(err);
  }
}; 