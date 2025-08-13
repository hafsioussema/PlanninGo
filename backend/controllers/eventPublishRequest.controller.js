const EventPublishRequestService = require('../services/eventPublishRequest.service');

// Créer une demande d'approbation
exports.createRequest = async (req, res, next) => {
    try {
        const userId = req.user._id;
        const { payload, files } = req.body;

        if (!payload) {
            return res.status(400).json({
                success: false,
                error: 'Payload de l\'événement requis'
            });
        }

        const request = await EventPublishRequestService.createRequest({
            creator: userId,
            payload,
            files
        });

        res.status(201).json({
            success: true,
            message: 'Demande d\'approbation envoyée avec succès',
            data: request
        });
    } catch (error) {
        next(error);
    }
};

// Obtenir toutes les demandes (admin seulement)
exports.getAllRequests = async (req, res, next) => {
    try {
        const { status } = req.query;
        const requests = await EventPublishRequestService.getAllRequests(status);
        res.json({
            success: true,
            data: requests
        });
    } catch (error) {
        next(error);
    }
};

// Obtenir les demandes de l'utilisateur connecté
exports.getUserRequests = async (req, res, next) => {
    try {
        const userId = req.user._id;
        const requests = await EventPublishRequestService.getUserRequests(userId);
        res.json({
            success: true,
            data: requests
        });
    } catch (error) {
        next(error);
    }
};

// Approuver une demande (admin seulement)
exports.approveRequest = async (req, res, next) => {
    try {
        const { requestId } = req.params;
        const reviewerId = req.user._id;
        const { decisionReason } = req.body;

        const result = await EventPublishRequestService.approveRequest(
            requestId,
            reviewerId,
            decisionReason
        );

        res.json({
            success: true,
            message: 'Demande approuvée avec succès',
            data: result
        });
    } catch (error) {
        next(error);
    }
};

// Rejeter une demande (admin seulement)
exports.rejectRequest = async (req, res, next) => {
    try {
        const { requestId } = req.params;
        const reviewerId = req.user._id;
        const { decisionReason } = req.body;

        const request = await EventPublishRequestService.rejectRequest(
            requestId,
            reviewerId,
            decisionReason
        );

        res.json({
            success: true,
            message: 'Demande rejetée',
            data: request
        });
    } catch (error) {
        next(error);
    }
};

// Obtenir une demande par ID
exports.getRequestById = async (req, res, next) => {
    try {
        const { requestId } = req.params;
        const request = await EventPublishRequestService.getRequestById(requestId);

        if (!request) {
            return res.status(404).json({
                success: false,
                error: 'Demande non trouvée'
            });
        }

        res.json({
            success: true,
            data: request
        });
    } catch (error) {
        next(error);
    }
};

