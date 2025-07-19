const locationService = require('../services/location.service');
const BadRequestError = require('../errors/BadRequestError');

exports.getUsersNear = async (req, res, next) => {
  try {
    const { longitude, latitude, maxDistance } = req.query;

    if (typeof longitude === 'undefined' || typeof latitude === 'undefined' || typeof maxDistance === 'undefined') {
      throw new BadRequestError('Longitude, latitude et maxDistance sont obligatoires');
    }
    if (isNaN(longitude) || isNaN(latitude) || isNaN(maxDistance)) {
      throw new BadRequestError('Longitude, latitude et maxDistance doivent être des nombres');
    }

    const users = await locationService.getUsersNear(parseFloat(longitude), parseFloat(latitude), parseInt(maxDistance));
    res.status(200).json({ message: 'Utilisateurs proches récupérés avec succès', users });
  } catch (err) {
    next(err);
  }
}; 