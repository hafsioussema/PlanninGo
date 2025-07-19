const messageService = require('../services/message.service');
const catchAsync = require('../middleware/catchAsync');

// Créer un nouveau message
exports.createMessage = catchAsync(async (req, res) => {
  const { content, activityId, messageType, imageUrl } = req.body;
  const senderId = req.user._id;

  if (!content || !activityId) {
    return res.status(400).json({ 
      success: false, 
      message: 'Contenu et ID de l\'activité requis' 
    });
  }

  const message = await messageService.createMessage({
    content,
    activity: activityId,
    sender: senderId,
    messageType: messageType || 'text',
    imageUrl
  });

  res.status(201).json({
    success: true,
    message: 'Message envoyé avec succès',
    data: message
  });
});

// Obtenir les messages d'une activité
exports.getMessagesByActivity = catchAsync(async (req, res) => {
  const { activityId } = req.params;
  const { page = 1, limit = 50 } = req.query;
  const userId = req.user._id;

  const messages = await messageService.getMessagesByActivity(
    activityId, 
    userId, 
    parseInt(page), 
    parseInt(limit)
  );

  res.json({
    success: true,
    data: messages,
    pagination: {
      page: parseInt(page),
      limit: parseInt(limit),
      hasMore: messages.length === parseInt(limit)
    }
  });
});

// Obtenir le nombre de messages non lus
exports.getUnreadCount = catchAsync(async (req, res) => {
  const { activityId } = req.params;
  const userId = req.user._id;

  const count = await messageService.getUnreadCount(activityId, userId);

  res.json({
    success: true,
    data: { unreadCount: count }
  });
});

// Modifier un message
exports.updateMessage = catchAsync(async (req, res) => {
  const { messageId } = req.params;
  const { content } = req.body;
  const userId = req.user._id;

  if (!content) {
    return res.status(400).json({ 
      success: false, 
      message: 'Contenu requis' 
    });
  }

  const message = await messageService.updateMessage(messageId, userId, content);

  res.json({
    success: true,
    message: 'Message modifié avec succès',
    data: message
  });
});

// Supprimer un message
exports.deleteMessage = catchAsync(async (req, res) => {
  const { messageId } = req.params;
  const userId = req.user._id;

  await messageService.deleteMessage(messageId, userId);

  res.json({
    success: true,
    message: 'Message supprimé avec succès'
  });
});

// Marquer tous les messages comme lus
exports.markAllAsRead = catchAsync(async (req, res) => {
  const { activityId } = req.params;
  const userId = req.user._id;

  await messageService.markAllAsRead(activityId, userId);

  res.json({
    success: true,
    message: 'Tous les messages marqués comme lus'
  });
});

// Obtenir les activités avec des messages non lus
exports.getActivitiesWithUnreadMessages = catchAsync(async (req, res) => {
  const userId = req.user._id;

  const activities = await messageService.getActivitiesWithUnreadMessages(userId);

  res.json({
    success: true,
    data: activities
  });
});

// Obtenir le dernier message d'une activité
exports.getLastMessage = catchAsync(async (req, res) => {
  const { activityId } = req.params;

  const lastMessage = await messageService.getLastMessage(activityId);

  res.json({
    success: true,
    data: lastMessage
  });
}); 