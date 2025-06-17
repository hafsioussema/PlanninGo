const Message = require('../models/Message');

async function createMessage(data) {
  const message = new Message(data);
  await message.save();
  return message;
}

async function getAllMessages() {
  return Message.find().populate('sender');
}

module.exports = { createMessage, getAllMessages }; 