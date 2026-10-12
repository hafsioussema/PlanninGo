import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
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
  String? _cameraError;
  final FaceRecognitionService _faceService = FaceRecognitionService();

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    if (mounted) {
      setState(() {
        _cameraError = null;
        _isCameraInitialized = false;
      });
    }

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (mounted) {
          setState(() {
            _cameraError = 'Aucune caméra détectée. Vérifiez que votre appareil possède une caméra.';
          });
        }
        return;
      }

      // Utiliser la caméra frontale de préférence
      final frontCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      await _controller?.dispose();
      _controller = CameraController(
        frontCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _controller!.initialize();
      if (mounted) {
        setState(() {
          _isCameraInitialized = true;
          _cameraError = null;
        });
      }
    } catch (e) {
      debugPrint('Error initializing camera: $e');
      if (mounted) {
        setState(() {
          _isCameraInitialized = false;
          _cameraError = 'Impossible d’ouvrir la caméra. Autorisez l’accès à la caméra dans Chrome, puis réessayez.';
        });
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
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.isRegistration ? 'Enregistrer un visage' : 'Vérifier un visage'),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.photo_camera_outlined, size: 56, color: Color(0xFF0F9D8A)),
                  const SizedBox(height: 16),
                  Text(
                    _cameraError ?? 'Connexion à la caméra…',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFF475569), height: 1.5),
                  ),
                  if (_cameraError != null) ...[
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: _initializeCamera,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Réessayer'),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Sur le Web, utilisez une connexion sécurisée (HTTPS ou localhost) et autorisez la caméra dans les paramètres du navigateur.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF64748B), fontSize: 12, height: 1.4),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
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
