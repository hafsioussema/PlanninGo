const TrustScoreService = require('../services/trustScore.service');

// Middleware pour vérifier le trust score avant la création d'événement
exports.checkTrustScoreForEventCreation = async (req, res, next) => {
    try {
        const userId = req.body.creator || req.user._id;
        const permission = await TrustScoreService.canCreateEvent(userId);
        
        if (!permission.allowed) {
            return res.status(403).json({
                success: false,
                error: 'Trust score insuffisant pour créer un événement',
                data: {
                    currentScore: permission.currentScore,
                    requiredScore: permission.minimumRequired,
                    message: `Votre score de confiance (${permission.currentScore}) est inférieur au minimum requis (${permission.minimumRequired})`
                }
            });
        }
        
        next();
    } catch (error) {
        console.error('Error checking trust score:', error);
        next(error);
    }
};

// Middleware pour vérifier les permissions avancées
exports.checkAdvancedPermissions = (requiredPermission) => {
    return async (req, res, next) => {
        try {
            const userId = req.user._id;
            const user = await require('../models/User').findById(userId);
            
            if (!user) {
                return res.status(404).json({
                    success: false,
                    error: 'Utilisateur non trouvé'
                });
            }
            
            const permissions = TrustScoreService.checkPermissions(user.trustScore.value);
            
            if (!permissions[requiredPermission]) {
                return res.status(403).json({
                    success: false,
                    error: `Permission insuffisante: ${requiredPermission}`,
                    data: {
                        currentScore: user.trustScore.value,
                        permissions: permissions
                    }
                });
            }
            
            req.userPermissions = permissions;
            next();
        } catch (error) {
            console.error('Error checking advanced permissions:', error);
            next(error);
        }
    };
};

// Middleware pour limiter le nombre d'événements par semaine
exports.checkEventCreationLimit = async (req, res, next) => {
    try {
        const userId = req.body.creator || req.user._id;
        const user = await require('../models/User').findById(userId);
        
        if (!user) {
            return res.status(404).json({
                success: false,
                error: 'Utilisateur non trouvé'
            });
        }
        
        const permissions = TrustScoreService.checkPermissions(user.trustScore.value);
        const maxEventsPerWeek = permissions.maxEventsPerWeek;
        
        // Compter les événements créés cette semaine
        const oneWeekAgo = new Date();
        oneWeekAgo.setDate(oneWeekAgo.getDate() - 7);
        
        const Activity = require('../models/Activity');
        const eventsThisWeek = await Activity.countDocuments({
            creator: userId,
            createdAt: { $gte: oneWeekAgo }
        });
        
        // Si score < 30, permettre l'envoi d'une demande d'approbation
        if (!permissions.canCreateEvent) {
            return res.status(403).json({
                success: false,
                error: 'Score de confiance insuffisant',
                data: {
                    currentEvents: eventsThisWeek,
                    maxAllowed: maxEventsPerWeek,
                    trustScore: user.trustScore.value,
                    message: 'Votre score de confiance est trop faible pour créer un événement directement. Vous pouvez envoyer une demande d\'approbation à un administrateur.',
                    requiresApproval: true
                }
            });
        }
        
        // Vérifier la limite d'événements par semaine
        if (eventsThisWeek >= maxEventsPerWeek) {
            return res.status(429).json({
                success: false,
                error: 'Limite d\'événements par semaine atteinte',
                data: {
                    currentEvents: eventsThisWeek,
                    maxAllowed: maxEventsPerWeek,
                    trustScore: user.trustScore.value,
                    message: `Vous avez atteint votre limite de ${maxEventsPerWeek} événements par semaine. Améliorez votre trust score pour créer plus d'événements.`
                }
            });
        }
        
        next();
    } catch (error) {
        console.error('Error checking event creation limit:', error);
        next(error);
    }
};

// Middleware pour automatiquement mettre à jour le trust score après certaines actions
exports.autoUpdateTrustScore = (action) => {
    return async (req, res, next) => {
        // Stocker l'action pour l'utiliser après la réponse
        req.trustScoreAction = action;
        
        // Intercepter la réponse pour mettre à jour le trust score après
        const originalSend = res.send;
        res.send = function(data) {
            // Appeler la méthode originale
            originalSend.call(this, data);
            
            // Mettre à jour le trust score de manière asynchrone
            if (res.statusCode >= 200 && res.statusCode < 300) {
                setImmediate(async () => {
                    try {
                        switch (action) {
                            case 'event_completed':
                                if (req.body.eventId) {
                                    await TrustScoreService.updateEventStats(req.body.eventId);
                                }
                                break;
                            case 'user_reported':
                                if (req.params.userId) {
                                    await TrustScoreService.handleReport(req.params.userId);
                                }
                                break;
                            case 'positive_review':
                                if (req.params.userId) {
                                    await TrustScoreService.handlePositiveReview(req.params.userId);
                                }
                                break;
                        }
                    } catch (error) {
                        console.error('Error auto-updating trust score:', error);
                    }
                });
            }
        };
        
        next();
    };
};

// Middleware pour ajouter les informations de trust score à la réponse
exports.addTrustScoreInfo = async (req, res, next) => {
    try {
        const userId = req.user._id;
        const user = await require('../models/User').findById(userId);
        
        if (user) {
            const trustLevel = TrustScoreService.getTrustLevel(user.trustScore.value);
            const permissions = TrustScoreService.checkPermissions(user.trustScore.value);
            
            req.userTrustInfo = {
                score: user.trustScore.value,
                level: trustLevel,
                permissions: permissions,
                lastUpdated: user.trustScore.lastUpdated
            };
        }
        
        next();
    } catch (error) {
        console.error('Error adding trust score info:', error);
        next();
    }
};
