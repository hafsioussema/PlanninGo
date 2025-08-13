const mongoose = require('mongoose');
const User = require('../models/User');
const Activity = require('../models/Activity');
const TrustScoreService = require('../services/trustScore.service');
require('dotenv').config();

async function initializeTrustScores() {
    try {
        // Connexion à la base de données
        await mongoose.connect(process.env.MONGODB_URI || 'mongodb://localhost:27017/planningo');
        console.log('Connecté à MongoDB');

        // Récupérer tous les utilisateurs
        const users = await User.find({});
        console.log(`Trouvé ${users.length} utilisateurs`);

        for (const user of users) {
            console.log(`\nTraitement de l'utilisateur: ${user.name} (${user.email})`);
            
            // Initialiser les facteurs du trust score s'ils n'existent pas
            if (!user.trustScore || !user.trustScore.factors) {
                user.trustScore = {
                    value: 50,
                    lastUpdated: new Date(),
                    factors: {
                        eventSuccessRate: 0,
                        participationRate: 0,
                        reportCount: 0,
                        positiveReviews: 0,
                        eventCount: 0
                    }
                };
            }

            // Calculer les statistiques réelles basées sur les activités existantes
            const createdActivities = await Activity.find({ creator: user._id });
            const participatedActivities = await Activity.find({ participants: user._id });

            console.log(`  - Activités créées: ${createdActivities.length}`);
            console.log(`  - Activités participées: ${participatedActivities.length}`);

            // Mettre à jour le nombre d'événements créés
            user.trustScore.factors.eventCount = createdActivities.length;

            // Calculer le taux de succès des événements (événements avec au moins 1 participant)
            if (createdActivities.length > 0) {
                const successfulEvents = createdActivities.filter(activity => 
                    activity.participants && activity.participants.length > 0
                ).length;
                user.trustScore.factors.eventSuccessRate = successfulEvents / createdActivities.length;
                console.log(`  - Taux de succès: ${(user.trustScore.factors.eventSuccessRate * 100).toFixed(1)}%`);
            }

            // Calculer le taux de participation (pour simplifier, on considère que tous les événements participés sont réussis)
            const totalParticipations = participatedActivities.length;
            if (totalParticipations > 0) {
                user.trustScore.factors.participationRate = 1; // 100% pour les participations confirmées
                console.log(`  - Taux de participation: 100%`);
            }

            // Sauvegarder les facteurs mis à jour
            await user.save();

            // Recalculer le trust score
            const newScore = await TrustScoreService.calculateTrustScore(user._id);
            console.log(`  - Nouveau trust score: ${newScore.toFixed(1)}/100`);

            // Afficher le niveau de confiance
            const trustLevel = TrustScoreService.getTrustLevel(newScore);
            console.log(`  - Niveau: ${trustLevel.level} (${trustLevel.description})`);
        }

        console.log('\n✅ Initialisation des trust scores terminée avec succès!');

        // Afficher les statistiques globales
        console.log('\n📊 Statistiques globales:');
        const allUsers = await User.find({}, 'trustScore name');
        const scores = allUsers.map(u => u.trustScore.value);
        const avgScore = scores.reduce((sum, score) => sum + score, 0) / scores.length;
        
        const distribution = {
            excellent: scores.filter(s => s >= 80).length,
            good: scores.filter(s => s >= 60 && s < 80).length,
            average: scores.filter(s => s >= 40 && s < 60).length,
            poor: scores.filter(s => s < 40).length
        };

        console.log(`Score moyen: ${avgScore.toFixed(1)}/100`);
        console.log(`Distribution:`);
        console.log(`  - Excellent (80-100): ${distribution.excellent} utilisateurs`);
        console.log(`  - Bon (60-79): ${distribution.good} utilisateurs`);
        console.log(`  - Moyen (40-59): ${distribution.average} utilisateurs`);
        console.log(`  - Faible (0-39): ${distribution.poor} utilisateurs`);

    } catch (error) {
        console.error('❌ Erreur lors de l\'initialisation des trust scores:', error);
    } finally {
        await mongoose.disconnect();
        console.log('Déconnecté de MongoDB');
    }
}

// Exécuter le script si appelé directement
if (require.main === module) {
    initializeTrustScores();
}

module.exports = initializeTrustScores;
