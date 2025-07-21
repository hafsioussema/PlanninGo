const Friendship = require('../models/Friendship');
const User = require('../models/User');
const mongoose = require('mongoose');

// Envoyer une invitation d'amitié
exports.invite = async (req, res, next) => {
  try {
    const { to } = req.body;
    const from = req.user._id;
    if (from.toString() === to) {
      return res.status(400).json({ message: "Vous ne pouvez pas vous inviter vous-même." });
    }
    // Vérifier si une invitation existe déjà
    const existing = await Friendship.findOne({
      $or: [
        { from, to },
        { from: to, to: from }
      ]
    });
    if (existing) {
      return res.status(400).json({ message: "Une invitation ou amitié existe déjà." });
    }
    const friendship = await Friendship.create({ from, to });
    res.status(201).json(friendship);
  } catch (err) {
    next(err);
  }
};

// Répondre à une invitation (accepter/refuser)
exports.respond = async (req, res, next) => {
  try {
    const { friendshipId, action } = req.body; // action: 'accepted' ou 'rejected'
    const userId = req.user._id;
    const friendship = await Friendship.findById(friendshipId);
    if (!friendship) return res.status(404).json({ message: "Invitation non trouvée." });
    if (friendship.to.toString() !== userId.toString()) {
      return res.status(403).json({ message: "Non autorisé." });
    }
    if (friendship.status !== 'pending') {
      return res.status(400).json({ message: "Déjà traité." });
    }
    friendship.status = action;
    await friendship.save();
    res.json(friendship);
  } catch (err) {
    next(err);
  }
};

// Lister mes amis
exports.listFriends = async (req, res, next) => {
  try {
    const userId = req.user._id;
    const friendships = await Friendship.find({
      $or: [
        { from: userId },
        { to: userId }
      ],
      status: 'accepted'
    }).populate('from to', 'name email photo preferences');
    // Retourner l'autre utilisateur comme "ami"
    const friends = friendships.map(f => {
      const friend = f.from._id.toString() === userId.toString() ? f.to : f.from;
      return friend;
    });
    res.json(friends);
  } catch (err) {
    next(err);
  }
};

// Lister mes invitations reçues et envoyées
exports.listRequests = async (req, res, next) => {
  try {
    const userId = req.user._id;
    const received = await Friendship.find({ to: userId, status: 'pending' }).populate('from', 'name email photo preferences');
    const sent = await Friendship.find({ from: userId, status: 'pending' }).populate('to', 'name email photo preferences');
    res.json({ received, sent });
  } catch (err) {
    next(err);
  }
};

module.exports = {
  invite: exports.invite,
  respond: exports.respond,
  listFriends: exports.listFriends,
  listRequests: exports.listRequests,
}; 