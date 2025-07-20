const User = require('../models/User');
const Activity = require('../models/Activity');
const mongoose = require('mongoose');

/**
 * Génère un programme personnalisé d'activités pour un utilisateur
 * @param {String} userId
 * @param {Array<String>} days (optionnel)
 * @param {Array<String>} dates (optionnel, format YYYY-MM-DD)
 * @returns {Promise<Array>} planning ordonné d'activités
 */
async function generateProgram(userId, days, dates) {
  // Récupérer l'utilisateur avec préférences, disponibilités, localisation
  const user = await User.findById(userId)
    .populate('preferences')
    .populate('availability');
  if (!user) throw new Error('Utilisateur non trouvé');

  // Récupérer les préférences et disponibilités
  const preferenceNames = user.preferences.map(p => p.name);
  const availabilityNames = user.availability.map(a => a.name);
  const userLocation = user.location;

  // Récupérer les activités compatibles (préférences, statut actif, collectives, à venir)
  let activities = await Activity.find({
    status: 'active',
    date: { $gte: new Date() },
    category: { $in: preferenceNames },
    eventType: 'public',
  })
    .populate('creator')
    .populate('participants');

  // Filtre de distance désactivé

  // Filtrer par dates précises si fournies
  if (Array.isArray(dates) && dates.length > 0) {
    activities = activities.filter(act => {
      const actDate = act.date.toISOString().slice(0, 10); // format YYYY-MM-DD
      return dates.includes(actDate);
    });
  } else if (Array.isArray(days) && days.length > 0) {
    // Sinon, filtrer par jours sélectionnés
    activities = activities.filter(act => {
      const dayName = act.date.toLocaleDateString('fr-FR', { weekday: 'long' }).toLowerCase();
      return days.some(d => dayName.includes(d.toLowerCase()));
    });
  } else {
    // Sinon, filtrer par disponibilité (nom du jour ou créneau)
    activities = activities.filter(act => {
      const dayName = act.date.toLocaleDateString('fr-FR', { weekday: 'long' });
      return availabilityNames.some(av => dayName.toLowerCase().includes(av.toLowerCase()));
    });
  }

  // Ordonner les activités par date et heure
  activities.sort((a, b) => a.date - b.date);

  // Générer un planning cohérent (enchaîner les activités du même jour, éviter les chevauchements)
  const planning = [];
  let lastEnd = null;
  for (const act of activities) {
    if (!lastEnd || act.date > lastEnd) {
      planning.push(act);
      // Suppose que chaque activité dure 2h
      lastEnd = new Date(act.date.getTime() + 2 * 60 * 60 * 1000);
    }
  }

  // Si aucun résultat, générer un planning type détaillé pour chaque date sélectionnée
  if (planning.length === 0 && Array.isArray(dates) && dates.length > 0) {
    // Planning type détaillé
    const defaultBlocks = [
      { start: '07:30', end: '08:00', label: 'Réveil et préparation' },
      { start: '08:00', end: '09:00', label: 'Petit-déjeuner' },
      { start: '09:00', end: '10:30', label: 'Sport ou marche' },
      { start: '10:30', end: '12:00', label: 'Lecture, détente, hobby' },
      { start: '12:00', end: '13:00', label: 'Déjeuner' },
      { start: '13:00', end: '14:30', label: 'Sieste ou relaxation' },
      { start: '14:30', end: '16:30', label: 'Balade, visite, activité' },
      { start: '16:30', end: '18:00', label: 'Temps libre, jeux, café' },
      { start: '18:00', end: '19:30', label: 'Préparation dîner, détente' },
      { start: '19:30', end: '20:30', label: 'Dîner' },
      { start: '20:30', end: '22:30', label: 'Film, série, temps en famille' },
      { start: '22:30', end: '23:00', label: 'Préparation au coucher' },
    ];
    for (const dateStr of dates) {
      for (const block of defaultBlocks) {
        // Personnalisation simple selon préférences
        let suggestion = block.label;
        if (block.label.includes('Sport') && preferenceNames.some(p => p.toLowerCase().includes('sport'))) {
          suggestion = 'Sport (selon vos préférences)';
        }
        if (block.label.includes('Lecture') && preferenceNames.some(p => p.toLowerCase().includes('lecture'))) {
          suggestion = 'Lecture (selon vos préférences)';
        }
        if (block.label.includes('Balade') && preferenceNames.some(p => p.toLowerCase().includes('balade'))) {
          suggestion = 'Balade (selon vos préférences)';
        }
        planning.push({
          title: suggestion,
          date: dateStr,
          start: block.start,
          end: block.end,
          type: 'suggestion',
        });
      }
    }
  }

  return planning;
}

module.exports = { generateProgram }; 