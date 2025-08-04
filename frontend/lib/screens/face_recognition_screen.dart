import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/face_recognition_service.dart';

class FaceRecognitionScreen extends StatefulWidget {
  final bool isRegistration;
  final String? userId;

  const FaceRecognitionScreen({
    Key? key,
    this.isRegistration = false,
    this.userId,
  }) : super(key: key);

  @override
  State<FaceRecognitionScreen> createState() => _FaceRecognitionScreenState();
}

class _FaceRecognitionScreenState extends State<FaceRecognitionScreen> {
  CameraController? _controller;
  bool _isCameraInitialized = false;
  bool _isProcessing = false;
  final FaceRecognitionService _faceService = FaceRecognitionService();

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) return;

    // Utiliser la caméra frontale de préférence
    final frontCamera = cameras.firstWhere(
      (camera) => camera.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );

    _controller = CameraController(
      frontCamera,
      ResolutionPreset.medium,
      enableAudio: false,
    );

    try {
      await _controller!.initialize();
      if (mounted) {
        setState(() => _isCameraInitialized = true);
      }
    } catch (e) {
      print('Error initializing camera: $e');
    }
  }

  Future<void> _requestCameraPermission() async {
    final status = await Permission.camera.request();
    if (status.isDenied) {
      // Montrer un dialogue expliquant pourquoi la caméra est nécessaire
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Permission requise'),
            content: const Text('La caméra est nécessaire pour la reconnaissance faciale'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    }
  }

  Future<void> _processImage() async {
    if (_isProcessing || _controller == null || !_controller!.value.isInitialized) {
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final image = await _controller!.takePicture();
      final imageBytes = await image.readAsBytes();
      final base64Image = _faceService.imageToBase64(imageBytes);

      if (widget.isRegistration && widget.userId != null) {
        // Enregistrement du visage
        final success = await _faceService.registerFace(widget.userId!, base64Image);
        if (mounted) {
          if (success) {
            _showMessage('Visage enregistré avec succès');
            Navigator.pop(context, true);
          } else {
            _showMessage('Échec de l\'enregistrement');
          }
        }
      } else {
        // Vérification du visage
        final result = await _faceService.verifyFace(base64Image);
        if (mounted) {
          if (result['matched']) {
            _showMessage('Visage reconnu!');
            Navigator.pop(context, result);
          } else {
            _showMessage('Visage non reconnu');
          }
        }
      }
    } catch (e) {
      print('Error processing image: $e');
      if (mounted) {
        _showMessage('Une erreur est survenue');
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isCameraInitialized) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isRegistration ? 'Enregistrer un visage' : 'Vérifier un visage'),
      ),
      body: Column(
        children: [
          Expanded(
            child: AspectRatio(
              aspectRatio: _controller!.value.aspectRatio,
              child: CameraPreview(_controller!),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: ElevatedButton(
              onPressed: _isProcessing ? null : _processImage,
              child: _isProcessing
                  ? const CircularProgressIndicator()
                  : const Text('Capturer'),
            ),
          ),
        ],
      ),
    );
  }
}
