const tf = require('@tensorflow/tfjs-node');
const faceapi = require('face-api.js');
const canvas = require('canvas');
const FaceRecognition = require('../models/FaceRecognition');
const { Canvas, Image, ImageData } = canvas;
faceapi.env.monkeyPatch({ Canvas, Image, ImageData });

class FaceRecognitionController {
    constructor() {
        this.initialized = false;
        this.initializeModels();
    }

    async initializeModels() {
        try {
            await faceapi.nets.ssdMobilenetv1.loadFromDisk('models');
            await faceapi.nets.faceLandmark68Net.loadFromDisk('models');
            await faceapi.nets.faceRecognitionNet.loadFromDisk('models');
            this.initialized = true;
        } catch (error) {
            console.error('Error loading face-api models:', error);
        }
    }

    async registerFace(req, res) {
        try {
            if (!this.initialized) {
                return res.status(500).json({ message: 'Face recognition system not initialized' });
            }

            const { userId, imageBase64 } = req.body;

            if (!userId || !imageBase64) {
                return res.status(400).json({ message: 'Missing required parameters' });
            }

            // Convert base64 to image
            const image = await canvas.loadImage(imageBase64);
            
            // Detect face in image
            const detection = await faceapi
                .detectSingleFace(image)
                .withFaceLandmarks()
                .withFaceDescriptor();

            if (!detection) {
                return res.status(400).json({ message: 'No face detected in image' });
            }

            // Store face descriptor in database
            const faceRecord = new FaceRecognition({
                userId,
                faceDescriptor: Array.from(detection.descriptor)
            });

            await faceRecord.save();

            res.status(201).json({ message: 'Face registered successfully' });
        } catch (error) {
            console.error('Error registering face:', error);
            res.status(500).json({ message: 'Error registering face' });
        }
    }

    async verifyFace(req, res) {
        try {
            if (!this.initialized) {
                return res.status(500).json({ message: 'Face recognition system not initialized' });
            }

            const { imageBase64 } = req.body;

            if (!imageBase64) {
                return res.status(400).json({ message: 'Missing image data' });
            }

            // Convert base64 to image
            const image = await canvas.loadImage(imageBase64);
            
            // Detect face in submitted image
            const detection = await faceapi
                .detectSingleFace(image)
                .withFaceLandmarks()
                .withFaceDescriptor();

            if (!detection) {
                return res.status(400).json({ message: 'No face detected in image' });
            }

            // Get all stored face descriptors
            const storedFaces = await FaceRecognition.find().populate('userId');
            
            if (storedFaces.length === 0) {
                return res.status(404).json({ message: 'No registered faces found' });
            }

            // Create face matcher
            const labeledDescriptors = storedFaces.map(record => {
                return new faceapi.LabeledFaceDescriptors(
                    record.userId.toString(),
                    [new Float32Array(record.faceDescriptor)]
                );
            });

            const faceMatcher = new faceapi.FaceMatcher(labeledDescriptors);
            
            // Find best match
            const match = faceMatcher.findBestMatch(detection.descriptor);

            if (match.distance < 0.6) { // Threshold for a good match
                const matchedFace = storedFaces.find(face => 
                    face.userId.toString() === match.label
                );

                // Update last used timestamp
                await FaceRecognition.findByIdAndUpdate(
                    matchedFace._id,
                    { lastUsed: new Date() }
                );

                res.json({
                    matched: true,
                    userId: match.label,
                    confidence: 1 - match.distance
                });
            } else {
                res.json({
                    matched: false,
                    message: 'No matching face found'
                });
            }
        } catch (error) {
            console.error('Error verifying face:', error);
            res.status(500).json({ message: 'Error verifying face' });
        }
    }
}

module.exports = new FaceRecognitionController();
