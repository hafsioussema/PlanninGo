// Script de migration pour remplir le champ requests à partir des anciens champs
const mongoose = require('mongoose');
const Activity = require('../models/Activity');

async function migrateRequests() {
  await mongoose.connect('mongodb://localhost:27017/planningo'); // adapte l'URL si besoin
  const activities = await Activity.find();
  for (const activity of activities) {
    const requests = [];
    // Ajoute les pendingParticipants comme demandes en attente
    for (const userId of activity.pendingParticipants || []) {
      requests.push({ user: userId, status: 'pending', date: new Date() });
    }
    // Ajoute les participants comme demandes acceptées
    for (const userId of activity.participants || []) {
      if (!requests.some(r => r.user.toString() === userId.toString())) {
        requests.push({ user: userId, status: 'accepted', date: new Date() });
      }
    }
    // Synchronise les tableaux participants et pendingParticipants avec requests
    activity.participants = requests.filter(r => r.status === 'accepted').map(r => r.user);
    activity.pendingParticipants = requests.filter(r => r.status === 'pending').map(r => r.user);
    activity.requests = requests;
    await activity.save();
    console.log(`Migrated activity ${activity.title}`);
  }
  await mongoose.disconnect();
  console.log('Migration terminée.');
}

migrateRequests(); 