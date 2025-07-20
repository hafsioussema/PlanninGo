const mongoose = require('mongoose');
const User = require('../models/User');
const Activity = require('../models/Activity');

const MONGODB_URI = process.env.MONGODB_URI || 'mongodb+srv://oussema:1hd6SfMTNDnK1WHU@cluster0.j1kiqlr.mongodb.net/planningo?retryWrites=true&w=majority&appName=Cluster0';

async function main() {
  try {
    await mongoose.connect(MONGODB_URI, { useNewUrlParser: true, useUnifiedTopology: true });
    // Récupérer un utilisateur existant
    const user = await User.findOne();
    if (!user) throw new Error('Aucun utilisateur trouvé');

    // Définir une date à venir (dans 3 jours à 10h)
    const date = new Date();
    date.setDate(date.getDate() + 3);
    date.setHours(10, 0, 0, 0);

    // Créer l'activité de test
    const activity = new Activity({
      title: 'Test Musique',
      description: 'Activité de test générée automatiquement',
      category: 'Musique',
      date,
      timeZone: 'Europe/Paris',
      city: 'TestVille',
      address: '123 rue de la Musique',
      location: user.location,
      showAddress: true,
      price: 0,
      currency: 'TND',
      eventType: 'public',
      creator: user._id,
      participants: [user._id],
      status: 'active',
    });
    await activity.save();
    console.log('Activité de test créée avec succès :', activity);
  } catch (err) {
    console.error('Erreur lors de la création de l\'activité de test :', err);
  } finally {
    mongoose.connection.close();
  }
}

main(); 