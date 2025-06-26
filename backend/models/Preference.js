const mongoose = require('mongoose');
const preferenceSchema = new mongoose.Schema({
  name: { type: String, required: true, unique: true }
});
module.exports = mongoose.model('Preference', preferenceSchema);

// Script d'initialisation des catégories d'intérêt
if (require.main === module) {
  const mongoose = require('mongoose');
  const categories = [
    'Activités entre amis',
    'Nouvelles rencontres',
    'Activités spontanées',
    'Partenaire de révision',
    "Partenaire d'idées professionnelles",
    'Programme automatique week-end/jours off'
  ];
  mongoose.connect(process.env.MONGODB_URI || 'mongodb://localhost:27017/planningo').then(async () => {
    for (const name of categories) {
      const exists = await module.exports.findOne({ name });
      if (!exists) {
        await module.exports.create({ name });
        console.log('Catégorie ajoutée :', name);
      }
    }
    console.log('Initialisation des catégories terminée.');
    process.exit(0);
  });
} 