const User = require('../models/User');

async function getUsersNear(longitude, latitude, maxDistance) {
  return User.find({
    location: {
      $near: {
        $geometry: {
          type: 'Point',
          coordinates: [longitude, latitude]
        },
        $maxDistance: maxDistance
      }
    }
  });
}

module.exports = { getUsersNear }; 