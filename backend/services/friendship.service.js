const Friendship = require('../models/Friendship');

// Créer une invitation d'amitié
exports.createInvitation = async (from, to) => {
  return Friendship.create({ from, to });
};

// Répondre à une invitation
exports.respondToInvitation = async (friendshipId, action) => {
  return Friendship.findByIdAndUpdate(friendshipId, { status: action }, { new: true });
};

// Lister les amis
exports.getFriends = async (userId) => {
  const friendships = await Friendship.find({
    $or: [ { from: userId }, { to: userId } ],
    status: 'accepted'
  });
  return friendships;
};

// Lister les invitations
exports.getRequests = async (userId) => {
  const received = await Friendship.find({ to: userId, status: 'pending' });
  const sent = await Friendship.find({ from: userId, status: 'pending' });
  return { received, sent };
}; 