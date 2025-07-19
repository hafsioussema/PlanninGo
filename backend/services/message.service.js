const Message = require('../models/Message');
const Activity = require('../models/Activity');
const User = require('../models/User');

// Créer un nouveau message
async function createMessage(data) {
  try {
    // Vérifier que l'utilisateur est participant ou créateur de l'activité
    const activity = await Activity.findById(data.activity).populate('participants');
    if (!activity) {
      throw new Error('Activité non trouvée');
    }

    const isParticipant = activity.participants.some(p => 
      p._id.toString() === data.sender.toString()
    );
    
    const isCreator = activity.creator.toString() === data.sender.toString();
    
    if (!isParticipant && !isCreator) {
      throw new Error('Vous devez être participant ou créateur pour envoyer un message');
    }

    const message = new Message({
      content: data.content,
      activity: data.activity,
      sender: data.sender,
      messageType: data.messageType || 'text',
      imageUrl: data.imageUrl
    });

    await message.save();
    
    // Retourner le message avec les données du sender
    return await message.populate('sender', 'name email profilePicture');
  } catch (error) {
    throw error;
  }
}

// Obtenir tous les messages d'une activité
async function getMessagesByActivity(activityId, userId, page = 1, limit = 50) {
  try {
    const skip = (page - 1) * limit;
    
    const messages = await Message.find({
      activity: activityId,
      isDeleted: false
    })
    .populate('sender', 'name email profilePicture')
    .sort({ createdAt: -1 })
    .skip(skip)
    .limit(limit);

    // Marquer les messages comme lus
    for (const message of messages) {
      if (message.sender._id.toString() !== userId.toString()) {
        await message.markAsRead(userId);
      }
    }

    return messages.reverse(); // Retourner dans l'ordre chronologique
  } catch (error) {
    throw error;
  }
}

// Obtenir le nombre de messages non lus
async function getUnreadCount(activityId, userId) {
  try {
    return await Message.getUnreadCount(activityId, userId);
  } catch (error) {
    throw error;
  }
}

// Modifier un message
async function updateMessage(messageId, userId, content) {
  try {
    const message = await Message.findById(messageId);
    if (!message) {
      throw new Error('Message non trouvé');
    }

    if (message.sender.toString() !== userId.toString()) {
      throw new Error('Vous ne pouvez modifier que vos propres messages');
    }

    message.content = content;
    message.isEdited = true;
    message.editedAt = new Date();

    await message.save();
    return await message.populate('sender', 'name email profilePicture');
  } catch (error) {
    throw error;
  }
}

// Supprimer un message (soft delete)
async function deleteMessage(messageId, userId) {
  try {
    const message = await Message.findById(messageId);
    if (!message) {
      throw new Error('Message non trouvé');
    }

    if (message.sender.toString() !== userId.toString()) {
      throw new Error('Vous ne pouvez supprimer que vos propres messages');
    }

    message.isDeleted = true;
    message.deletedAt = new Date();

    await message.save();
    return { success: true };
  } catch (error) {
    throw error;
  }
}

// Marquer tous les messages d'une activité comme lus
async function markAllAsRead(activityId, userId) {
  try {
    await Message.updateMany(
      {
        activity: activityId,
        sender: { $ne: userId },
        'readBy.user': { $ne: userId },
        isDeleted: false
      },
      {
        $push: {
          readBy: {
            user: userId,
            readAt: new Date()
          }
        }
      }
    );
    return { success: true };
  } catch (error) {
    throw error;
  }
}

// Obtenir les dernières activités avec des messages non lus
async function getActivitiesWithUnreadMessages(userId) {
  try {
    // Trouver les activités où l'utilisateur est participant OU créateur
    const activities = await Activity.find({
      $or: [
        { participants: userId },
        { creator: userId }
      ]
    }).populate('creator', 'name');

    const activitiesWithUnread = [];
    
    for (const activity of activities) {
      const unreadCount = await Message.getUnreadCount(activity._id, userId);
      if (unreadCount > 0) {
        activitiesWithUnread.push({
          activity: activity,
          unreadCount: unreadCount
        });
      }
    }

    return activitiesWithUnread;
  } catch (error) {
    throw error;
  }
}

// Obtenir le dernier message d'une activité
async function getLastMessage(activityId) {
  try {
    return await Message.findOne({
      activity: activityId,
      isDeleted: false
    })
    .populate('sender', 'name')
    .sort({ createdAt: -1 });
  } catch (error) {
    throw error;
  }
}

module.exports = {
  createMessage,
  getMessagesByActivity,
  getUnreadCount,
  updateMessage,
  deleteMessage,
  markAllAsRead,
  getActivitiesWithUnreadMessages,
  getLastMessage
}; 