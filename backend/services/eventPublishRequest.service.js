const EventPublishRequest = require('../models/EventPublishRequest');
const Activity = require('../models/Activity');
const activityService = require('./activity.service');
const AppError = require('../errors/AppError');

class EventPublishRequestService {
    // Créer une nouvelle demande d'approbation
    static async createRequest(data) {
        const request = new EventPublishRequest({
            creator: data.creator,
            payload: data.payload,
            files: data.files || {}
        });
        await request.save();
        return request;
    }

    // Obtenir toutes les demandes (pour les admins)
    static async getAllRequests(status = null) {
        const filter = {};
        if (status) {
            filter.status = status;
        }
        return EventPublishRequest.find(filter)
            .populate('creator', 'name email')
            .populate('reviewer', 'name email')
            .populate('createdActivity')
            .sort({ createdAt: -1 });
    }

    // Obtenir les demandes d'un utilisateur
    static async getUserRequests(userId) {
        return EventPublishRequest.find({ creator: userId })
            .populate('reviewer', 'name email')
            .populate('createdActivity')
            .sort({ createdAt: -1 });
    }

    // Approuver une demande
    static async approveRequest(requestId, reviewerId, decisionReason = null) {
        const request = await EventPublishRequest.findById(requestId);
        if (!request) {
            throw new AppError('Demande non trouvée', 404);
        }

        if (request.status !== 'pending') {
            throw new AppError('Cette demande a déjà été traitée', 409);
        }

        // Créer l'activité
        const activity = await activityService.createActivity(request.payload);
        
        // Mettre à jour la demande
        request.status = 'approved';
        request.reviewer = reviewerId;
        request.reviewedAt = new Date();
        request.decisionReason = decisionReason;
        request.createdActivity = activity._id;
        await request.save();

        return { request, activity };
    }

    // Rejeter une demande
    static async rejectRequest(requestId, reviewerId, decisionReason = null) {
        const request = await EventPublishRequest.findById(requestId);
        if (!request) {
            throw new AppError('Demande non trouvée', 404);
        }

        if (request.status !== 'pending') {
            throw new AppError('Cette demande a déjà été traitée', 409);
        }

        request.status = 'rejected';
        request.reviewer = reviewerId;
        request.reviewedAt = new Date();
        request.decisionReason = decisionReason;
        await request.save();

        return request;
    }

    // Obtenir une demande par ID
    static async getRequestById(requestId) {
        return EventPublishRequest.findById(requestId)
            .populate('creator', 'name email')
            .populate('reviewer', 'name email')
            .populate('createdActivity');
    }
}

module.exports = EventPublishRequestService; 