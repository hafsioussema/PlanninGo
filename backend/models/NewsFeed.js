const mongoose = require('mongoose');

const newsFeedSchema = new mongoose.Schema({
  // Ajoute les champs nécessaires selon l'évolution du projet
});

module.exports = mongoose.model('NewsFeed', newsFeedSchema); 