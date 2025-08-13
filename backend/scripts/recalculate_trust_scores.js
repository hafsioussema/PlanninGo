const mongoose = require('mongoose');
const TrustScoreService = require('../services/trustScore.service');
const User = require('../models/User');
require('dotenv').config();

async function recalculateAllTrustScores() {
    try {
        // Connexion à MongoDB
        await mongoose.connect(process.env.MONGODB_URI);
        console.log('✅ Connecté à MongoDB');

        // Récupérer tous les utilisateurs
        const users = await User.find({});
        console.log(`📊 ${users.length} utilisateurs trouvés`);

        let updatedCount = 0;
        let errorCount = 0;

        for (const user of users) {
            try {
                const oldScore = user.trustScore.value;
                const newScore = await TrustScoreService.calculateTrustScore(user._id);
                
                console.log(`👤 ${user.name || user.email}: ${oldScore} → ${newScore}`);
                
                if (oldScore !== newScore) {
                    updatedCount++;
                }
            } catch (error) {
                console.error(`❌ Erreur pour ${user.name || user.email}:`, error.message);
                errorCount++;
            }
        }

        console.log('\n📈 Résumé:');
        console.log(`✅ ${updatedCount} scores mis à jour`);
        console.log(`❌ ${errorCount} erreurs`);
        console.log(`📊 ${users.length - errorCount} utilisateurs traités avec succès`);

    } catch (error) {
        console.error('❌ Erreur générale:', error);
    } finally {
        await mongoose.disconnect();
        console.log('🔌 Déconnecté de MongoDB');
    }
}

// Exécuter le script
recalculateAllTrustScores(); 