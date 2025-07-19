require('dotenv').config();
const mongoose = require('mongoose');
const Category = require('../models/Category');
const Preference = require('../models/Preference');

async function initCategories() {
  try {
    const mongoURI = process.env.MONGODB_URI || 'mongodb://localhost:27017/planningo';
    await mongoose.connect(mongoURI);
    
    // Supprimer les catégories existantes
    await Category.deleteMany({});
    
    // Créer les catégories par défaut
    const categories = [
      { name: 'Sport', icon: '🏃‍♂️', description: 'Activités sportives et fitness' },
      { name: 'Musique', icon: '🎵', description: 'Concerts et événements musicaux' },
      { name: 'Art & Culture', icon: '🎨', description: 'Expositions et événements culturels' },
      { name: 'Technologie', icon: '💻', description: 'Conférences et événements tech' },
      { name: 'Cuisine', icon: '🍳', description: 'Ateliers culinaires et gastronomie' },
      { name: 'Voyage', icon: '✈️', description: 'Événements de voyage et découverte' },
      { name: 'Éducation', icon: '📚', description: 'Formations et événements éducatifs' },
      { name: 'Business', icon: '💼', description: 'Événements professionnels et networking' },
      { name: 'Santé & Bien-être', icon: '🧘‍♀️', description: 'Activités de bien-être' },
      { name: 'Jeux', icon: '🎮', description: 'Événements de jeux et divertissement' },
    ];
    
    await Category.insertMany(categories);
    console.log('✅ Catégories initialisées avec succès');
    
    // Supprimer les préférences existantes
    await Preference.deleteMany({});
    
    // Créer les préférences par défaut
    const preferences = [
      { name: 'Activités en plein air', icon: '🌳', description: 'Activités en extérieur' },
      { name: 'Événements culturels', icon: '🎭', description: 'Théâtre, expositions, musées' },
      { name: 'Networking', icon: '🤝', description: 'Événements professionnels' },
      { name: 'Apprentissage', icon: '📖', description: 'Formations et conférences' },
      { name: 'Divertissement', icon: '🎪', description: 'Événements de divertissement' },
      { name: 'Sport & Fitness', icon: '💪', description: 'Activités sportives' },
      { name: 'Musique & Concerts', icon: '🎤', description: 'Concerts et festivals' },
      { name: 'Gastronomie', icon: '🍽️', description: 'Événements culinaires' },
    ];
    
    await Preference.insertMany(preferences);
    console.log('✅ Préférences initialisées avec succès');
    
    await mongoose.disconnect();
    console.log('✅ Base de données initialisée avec succès');
  } catch (error) {
    console.error('❌ Erreur lors de l\'initialisation:', error);
    process.exit(1);
  }
}

initCategories(); 