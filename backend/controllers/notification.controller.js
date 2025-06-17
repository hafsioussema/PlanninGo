const notificationService = require('../services/notification.service');

exports.createNotification = async (req, res, next) => {
  try {
    const { content, sendDate, recipient } = req.body;
    if (!content || !sendDate || !recipient) {
      return res.status(400).json({ error: 'Champs obligatoires manquants' });
    }
    const notification = await notificationService.createNotification({ content, sendDate, recipient });
    res.status(201).json({ message: 'Notification créée', notification });
  } catch (err) {
    next(err);
  }
};

exports.getAllNotifications = async (req, res, next) => {
  try {
    const notifications = await notificationService.getAllNotifications();
    res.json(notifications);
  } catch (err) {
    next(err);
  }
}; 