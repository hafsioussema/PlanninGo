const User = require('../models/User');
const Activity = require('../models/Activity');

class TrustScoreService {
    // Calculer le trust score en fonction des différents facteurs
    static async calculateTrustScore(userId) {
        const user = await User.findById(userId);
        if (!user) throw new Error('User not found');

        const {
            eventSuccessRate,
            participationRate,
            reportCount,
            positiveReviews,
            eventCount
        } = user.trustScore.factors;

        // Poids des différents facteurs
        const weights = {
            eventSuccessRate: 0.3,
            participationRate: 0.2,
            reportCount: -0.2,
            positiveReviews: 0.2,
            eventCount: 0.1
        };

        // Calcul du score
        let score = 50; // Score de base

        // Appliquer les termes dépendants du vécu (succès/participation) seulement si l'utilisateur a des événements
        if (eventCount > 0) {
            score += (eventSuccessRate * weights.eventSuccessRate * 100);
            score += (participationRate * weights.participationRate * 100);
        }

        // Appliquer l'effet des avis positifs
        const positiveReviewsBonus = Math.min(positiveReviews * 5, 20); // Max 20 points pour les avis
        score += positiveReviewsBonus;

        // Appliquer l'effet des signalements (impact plus fort)
        const reportPenalty = Math.min(reportCount * 8, 40); // 8 points par signalement, max 40 points
        score -= reportPenalty;

        // Bonus d'expérience en fonction du volume d'événements
        if (eventCount > 0) {
            score += (Math.min(eventCount / 10, 1) * weights.eventCount * 100); // Max bonus pour 10 événements
        }

        // Bonus pour les nouveaux utilisateurs (grace period) - réduit
        const createdAt = user.createdAt ? new Date(user.createdAt) : null;
        const accountAge = createdAt ? ((new Date() - createdAt) / (1000 * 60 * 60 * 24)) : Number.POSITIVE_INFINITY; // en jours
        if (accountAge < 7 && eventCount === 0 && reportCount === 0) {
            score = Math.max(score, 30); // Score minimum réduit pour nouveaux utilisateurs sans signalements
        }

        // Limiter le score entre 0 et 100
        score = Math.max(0, Math.min(100, score));

        // Mise à jour du score
        user.trustScore.value = score;
        user.trustScore.lastUpdated = new Date();
        await user.save();

        return score;
    }

    // Mettre à jour les facteurs après un événement
    static async updateFactors(userId, updates) {
        const user = await User.findById(userId);
        if (!user) throw new Error('User not found');

        Object.keys(updates).forEach(factor => {
            if (user.trustScore.factors.hasOwnProperty(factor)) {
                user.trustScore.factors[factor] = updates[factor];
            }
        });

        await user.save();
        return this.calculateTrustScore(userId);
    }

    // Vérifier si un utilisateur peut créer un événement
    static async canCreateEvent(userId) {
        const user = await User.findById(userId);
        if (!user) throw new Error('User not found');

        const minimumScore = 30; // Score minimum requis pour créer un événement
        return {
            allowed: user.trustScore.value >= minimumScore,
            currentScore: user.trustScore.value,
            minimumRequired: minimumScore
        };
    }

    // Mettre à jour le score après un signalement
    static async handleReport(userId) {
        // Désormais géré par la modération admin (report.service.reviewReport)
        return this.calculateTrustScore(userId);
    }

    // Mettre à jour le score après un avis positif
    static async handlePositiveReview(userId) {
        const user = await User.findById(userId);
        if (!user) throw new Error('User not found');

        user.trustScore.factors.positiveReviews += 1;
        await user.save();
        return this.calculateTrustScore(userId);
    }

    // Mettre à jour les statistiques après la fin d'un événement
    static async updateEventStats(eventId) {
        try {
            const activity = await Activity.findById(eventId).populate('creator participants');
            if (!activity) throw new Error('Activity not found');

            const creator = activity.creator;
            const participants = activity.participants;

            // Mettre à jour les stats du créateur
            creator.trustScore.factors.eventCount += 1;
            
            // Calculer le taux de succès (événement réussi si au moins 1 participant)
            const eventSuccess = participants.length > 0;
            const currentSuccessRate = creator.trustScore.factors.eventSuccessRate;
            const eventCount = creator.trustScore.factors.eventCount;
            
            // Moyenne pondérée du taux de succès
            creator.trustScore.factors.eventSuccessRate = 
                ((currentSuccessRate * (eventCount - 1)) + (eventSuccess ? 1 : 0)) / eventCount;

            await creator.save();
            await this.calculateTrustScore(creator._id);

            // Mettre à jour les stats des participants
            for (const participant of participants) {
                participant.trustScore.factors.eventCount += 1;
                
                // Calculer le taux de participation (toujours 1 pour les participants confirmés)
                const currentParticipationRate = participant.trustScore.factors.participationRate;
                const participantEventCount = participant.trustScore.factors.eventCount;
                
                participant.trustScore.factors.participationRate = 
                    ((currentParticipationRate * (participantEventCount - 1)) + 1) / participantEventCount;

                await participant.save();
                await this.calculateTrustScore(participant._id);
            }

            return { success: true, message: 'Event stats updated successfully' };
        } catch (error) {
            console.error('Error updating event stats:', error);
            throw error;
        }
    }

    // Obtenir le niveau de confiance basé sur le score
    static getTrustLevel(score) {
        if (score >= 80) return { level: 'Excellent', color: '#4CAF50', description: 'Utilisateur très fiable' };
        if (score >= 60) return { level: 'Bon', color: '#8BC34A', description: 'Utilisateur fiable' };
        if (score >= 40) return { level: 'Moyen', color: '#FF9800', description: 'Utilisateur moyennement fiable' };
        return { level: 'Faible', color: '#F44336', description: 'Utilisateur peu fiable' };
    }

    // Obtenir des recommandations pour améliorer le trust score
    static getTrustScoreRecommendations(user) {
        const recommendations = [];
        const factors = user.trustScore.factors;

        if (factors.eventCount === 0) {
            recommendations.push({
                type: 'create_event',
                message: 'Créez votre premier événement pour commencer à construire votre réputation',
                priority: 'high'
            });
        }

        if (factors.eventSuccessRate < 0.7 && factors.eventCount > 0) {
            recommendations.push({
                type: 'improve_events',
                message: 'Améliorez la qualité de vos événements pour attirer plus de participants',
                priority: 'medium'
            });
        }

        if (factors.participationRate < 0.8 && factors.eventCount > 0) {
            recommendations.push({
                type: 'participate_more',
                message: 'Participez plus régulièrement aux événements auxquels vous vous inscrivez',
                priority: 'high'
            });
        }

        if (factors.reportCount > factors.eventCount * 0.1) {
            recommendations.push({
                type: 'reduce_reports',
                message: 'Respectez les règles de la communauté pour éviter les signalements',
                priority: 'critical'
            });
        }

        if (factors.positiveReviews < factors.eventCount * 0.5) {
            recommendations.push({
                type: 'get_reviews',
                message: 'Encouragez les participants à laisser des avis positifs après vos événements',
                priority: 'low'
            });
        }

        return recommendations;
    }

    // Vérifier les permissions basées sur le trust score
    static checkPermissions(score) {
        return {
            canCreateEvent: score >= 30,
            canCreatePremiumEvent: score >= 60,
            canModerateEvents: score >= 80,
            maxEventsPerWeek: score >= 70 ? 10 : score >= 50 ? 5 : score >= 30 ? 3 : 1,
            canInviteUsers: score >= 40
        };
    }
}

module.exports = TrustScoreService;
