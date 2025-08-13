const TrustScoreService = require('../services/trustScore.service');
const User = require('../models/User');
const catchAsync = require('../middleware/catchAsync');

// Obtenir le trust score d'un utilisateur
exports.getTrustScore = catchAsync(async (req, res) => {
    const user = await User.findById(req.params.userId);
    if (!user) {
        return res.status(404).json({ 
            success: false,
            error: 'Utilisateur non trouvé' 
        });
    }

    res.json({
        success: true,
        data: {
            trustScore: user.trustScore
        }
    });
});

// Recalculer le trust score d'un utilisateur
exports.recalculateTrustScore = catchAsync(async (req, res) => {
    const newScore = await TrustScoreService.calculateTrustScore(req.params.userId);
    
    res.json({
        success: true,
        data: {
            newScore,
            message: 'Trust score recalculé avec succès'
        }
    });
});

// Ajouter un avis positif (une seule fois par reviewer/target)
exports.addPositiveReview = catchAsync(async (req, res) => {
    const reviewerId = req.user && req.user._id ? req.user._id.toString() : null;
    if (!reviewerId) {
        return res.status(401).json({ success: false, error: 'Non authentifié' });
    }
    if (reviewerId === req.params.userId) {
        return res.status(400).json({ success: false, error: 'Vous ne pouvez pas vous évaluer vous-même' });
    }

    const Review = require('../models/Review');
    // Check if a review already exists
    const existing = await Review.findOne({ reviewer: reviewerId, targetUser: req.params.userId });
    if (existing) {
        return res.status(409).json({ success: false, error: 'Vous avez déjà donné un avis à cet utilisateur' });
    }
    // Create review record then update score
    await Review.create({ reviewer: reviewerId, targetUser: req.params.userId, type: 'positive', comment: req.body?.comment });
    const newScore = await TrustScoreService.handlePositiveReview(req.params.userId);
    res.status(201).json({ success: true, data: { newScore, message: 'Avis positif ajouté avec succès' } });
});

// Signaler un utilisateur
exports.reportUser = catchAsync(async (req, res) => {
    const reporterId = req.user && req.user._id ? req.user._id.toString() : null;
    const { reason } = req.body;

    if (!reporterId) {
        return res.status(401).json({ success: false, error: 'Non authentifié' });
    }
    if (reporterId === req.params.userId) {
        return res.status(400).json({ success: false, error: 'Vous ne pouvez pas vous signaler vous-même' });
    }

    // Créer un Report en statut pending. La baisse du score se fera après validation admin
    const Report = require('../models/Report');
    try {
        const report = await Report.create({
            reason: reason || 'report',
            reporter: reporterId,
            targetUser: req.params.userId,
            reportedContent: 'user',
            status: 'pending'
        });

        res.status(201).json({
            success: true,
            data: {
                report,
                message: 'Signalement créé et en attente de validation admin'
            }
        });
    } catch (err) {
        // Gestion des doublons (index unique)
        if (err && err.code === 11000) {
            return res.status(409).json({ success: false, error: 'Vous avez déjà signalé cet utilisateur' });
        }
        throw err;
    }
});

// Vérifier si un utilisateur peut créer un événement
exports.checkEventCreationPermission = catchAsync(async (req, res) => {
    const permission = await TrustScoreService.canCreateEvent(req.params.userId);
    
    res.json({
        success: true,
        data: permission
    });
});

// Mettre à jour les facteurs du trust score
exports.updateTrustScoreFactors = catchAsync(async (req, res) => {
    const { factors } = req.body;
    
    if (!factors || typeof factors !== 'object') {
        return res.status(400).json({
            success: false,
            error: 'Les facteurs doivent être fournis sous forme d\'objet'
        });
    }

    const newScore = await TrustScoreService.updateFactors(req.params.userId, factors);
    
    res.json({
        success: true,
        data: {
            newScore,
            message: 'Facteurs mis à jour avec succès'
        }
    });
});

// Obtenir l'historique du trust score (si implémenté)
exports.getTrustScoreHistory = catchAsync(async (req, res) => {
    // Cette fonctionnalité pourrait être ajoutée plus tard
    // Pour l'instant, on retourne juste le score actuel
    const user = await User.findById(req.params.userId);
    if (!user) {
        return res.status(404).json({ 
            success: false,
            error: 'Utilisateur non trouvé' 
        });
    }

    res.json({
        success: true,
        data: {
            history: [{
                score: user.trustScore.value,
                date: user.trustScore.lastUpdated,
                factors: user.trustScore.factors
            }],
            message: 'Historique du trust score (fonctionnalité basique)'
        }
    });
});

// Obtenir les statistiques globales des trust scores
exports.getTrustScoreStats = catchAsync(async (req, res) => {
    const users = await User.find({}, 'trustScore');
    
    const scores = users.map(user => user.trustScore.value);
    const averageScore = scores.reduce((sum, score) => sum + score, 0) / scores.length;
    const maxScore = Math.max(...scores);
    const minScore = Math.min(...scores);
    
    // Distribution par tranches
    const distribution = {
        excellent: scores.filter(s => s >= 80).length,
        good: scores.filter(s => s >= 60 && s < 80).length,
        average: scores.filter(s => s >= 40 && s < 60).length,
        poor: scores.filter(s => s < 40).length
    };

    res.json({
        success: true,
        data: {
            totalUsers: users.length,
            averageScore: Math.round(averageScore * 100) / 100,
            maxScore,
            minScore,
            distribution
        }
    });
});

// Obtenir le niveau de confiance d'un utilisateur
exports.getTrustLevel = catchAsync(async (req, res) => {
    const user = await User.findById(req.params.userId);
    if (!user) {
        return res.status(404).json({ 
            success: false,
            error: 'Utilisateur non trouvé' 
        });
    }

    const trustLevel = TrustScoreService.getTrustLevel(user.trustScore.value);
    
    res.json({
        success: true,
        data: {
            score: user.trustScore.value,
            ...trustLevel
        }
    });
});

// Obtenir des recommandations pour améliorer le trust score
exports.getTrustScoreRecommendations = catchAsync(async (req, res) => {
    const user = await User.findById(req.params.userId);
    if (!user) {
        return res.status(404).json({ 
            success: false,
            error: 'Utilisateur non trouvé' 
        });
    }

    const recommendations = TrustScoreService.getTrustScoreRecommendations(user);
    
    res.json({
        success: true,
        data: {
            currentScore: user.trustScore.value,
            recommendations
        }
    });
});

// Obtenir les permissions basées sur le trust score
exports.getTrustScorePermissions = catchAsync(async (req, res) => {
    const user = await User.findById(req.params.userId);
    if (!user) {
        return res.status(404).json({ 
            success: false,
            error: 'Utilisateur non trouvé' 
        });
    }

    const permissions = TrustScoreService.checkPermissions(user.trustScore.value);
    
    res.json({
        success: true,
        data: {
            currentScore: user.trustScore.value,
            permissions
        }
    });
});

// Mettre à jour les statistiques après un événement
exports.updateEventStats = catchAsync(async (req, res) => {
    const { eventId } = req.body;
    
    if (!eventId) {
        return res.status(400).json({
            success: false,
            error: 'L\'ID de l\'événement est requis'
        });
    }

    const result = await TrustScoreService.updateEventStats(eventId);
    
    res.json({
        success: true,
        data: result
    });
});
