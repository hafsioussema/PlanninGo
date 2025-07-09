const activityService = require('../services/activity.service');

exports.createActivity = async (req, res, next) => {
  try {
    // Champs texte/numérique
    const {
      title, description, category, date, timeZone, registrationEndDate,
      repeat, city, address, showAddress, price, currency, eventType,
      creator, participants, messages, status
    } = req.body;

    // Champs obligatoires
    if (!title || !description || !category || !date || !creator) {
      return res.status(400).json({ error: 'Champs obligatoires manquants' });
    }

    // Gestion des fichiers uploadés
    let thumbnail = undefined;
    let images = [];
    if (req.files) {
      if (req.files.thumbnail && req.files.thumbnail[0]) {
        thumbnail = req.files.thumbnail[0].filename;
      }
      if (req.files.images) {
        images = req.files.images.map(file => file.filename);
      }
    }

    // Gestion de la localisation (optionnelle)
    let location = undefined;
    if (req.body.longitude && req.body.latitude) {
      location = {
        type: 'Point',
        coordinates: [parseFloat(req.body.longitude), parseFloat(req.body.latitude)]
      };
    }

    // Gestion de la répétition (optionnelle)
    let repeatObj = { enabled: false, days: [] };
    if (repeat) {
      try {
        repeatObj = typeof repeat === 'string' ? JSON.parse(repeat) : repeat;
      } catch (e) {}
    }

    const activityData = {
      title,
      description,
      category,
      date,
      timeZone,
      registrationEndDate,
      repeat: repeatObj,
      city,
      address,
      location,
      showAddress,
      price,
      currency,
      eventType,
      thumbnail,
      images,
      creator,
      participants,
      messages,
      status
    };

    const activity = await activityService.createActivity(activityData);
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

exports.updateActivity = async (req, res, next) => {
  try {
    const id = req.params.id;
    const {
      title, description, category, date, timeZone, registrationEndDate,
      repeat, city, address, showAddress, price, currency, eventType,
      creator, participants, messages, status
    } = req.body;

    // Gestion des fichiers uploadés
    let thumbnail = undefined;
    let images = [];
    if (req.files) {
      if (req.files.thumbnail && req.files.thumbnail[0]) {
        thumbnail = req.files.thumbnail[0].filename;
      }
      if (req.files.images) {
        images = req.files.images.map(file => file.filename);
      }
    }

    // Gestion de la localisation (optionnelle)
    let location = undefined;
    if (req.body.longitude && req.body.latitude) {
      location = {
        type: 'Point',
        coordinates: [parseFloat(req.body.longitude), parseFloat(req.body.latitude)]
      };
    }

    // Gestion de la répétition (optionnelle)
    let repeatObj = { enabled: false, days: [] };
    if (repeat) {
      try {
        repeatObj = typeof repeat === 'string' ? JSON.parse(repeat) : repeat;
      } catch (e) {}
    }

    const updateData = {
      title,
      description,
      category,
      date,
      timeZone,
      registrationEndDate,
      repeat: repeatObj,
      city,
      address,
      location,
      showAddress,
      price,
      currency,
      eventType,
      creator,
      participants,
      messages,
      status
    };
    // Nettoyage : ne garde que les champs définis
    Object.keys(updateData).forEach(key => {
      if (updateData[key] === undefined) delete updateData[key];
    });
    if (thumbnail) updateData.thumbnail = thumbnail;
    if (images && images.length > 0) updateData.images = images;

    const updated = await activityService.updateActivity(id, updateData);
    if (!updated) return res.status(404).json({ error: 'Activité non trouvée' });
    res.json({ message: 'Activité modifiée', activity: updated });
  } catch (err) {
    next(err);
  }
};

exports.deleteActivity = async (req, res, next) => {
  try {
    const id = req.params.id;
    const deleted = await activityService.deleteActivity(id);
    if (!deleted) return res.status(404).json({ error: 'Activité non trouvée' });
    res.status(204).send();
  } catch (err) {
    next(err);
  }
}; 