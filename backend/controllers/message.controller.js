const messageService = require('../services/message.service');

exports.createMessage = async (req, res, next) => {
  try {
    const { content, sendDate, sender } = req.body;
    if (!content || !sendDate || !sender) {
      return res.status(400).json({ error: 'Champs obligatoires manquants' });
    }
    const message = await messageService.createMessage({ content, sendDate, sender });
    res.status(201).json({ message: 'Message créé', message });
  } catch (err) {
    next(err);
  }
};

exports.getAllMessages = async (req, res, next) => {
  try {
    const messages = await messageService.getAllMessages();
    res.json(messages);
  } catch (err) {
    next(err);
  }
}; 