import 'package:flutter/material.dart';
import 'package:planningo/screens/face_recognition_screen.dart';

class UserAvatarWithFaceRecognition extends StatefulWidget {
  final String userId;
  final String? imageUrl;
  final double size;
  final Function(bool)? onFaceRecognitionComplete;

  const UserAvatarWithFaceRecognition({
    Key? key,
    required this.userId,
    this.imageUrl,
    this.size = 100,
    this.onFaceRecognitionComplete,
  }) : super(key: key);

  @override
  State<UserAvatarWithFaceRecognition> createState() => _UserAvatarWithFaceRecognitionState();
}

class _UserAvatarWithFaceRecognitionState extends State<UserAvatarWithFaceRecognition> {
  bool _isRegistered = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _showFaceRecognitionOptions,
      child: Stack(
        children: [
          CircleAvatar(
            radius: widget.size / 2,
            backgroundImage: widget.imageUrl != null
                ? NetworkImage(widget.imageUrl!)
                : null,
            child: widget.imageUrl == null
                ? Icon(Icons.person, size: widget.size * 0.6)
                : null,
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: _isRegistered ? Colors.green : Colors.grey,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: Icon(
                _isRegistered ? Icons.face : Icons.face_outlined,
                size: widget.size * 0.25,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showFaceRecognitionOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.person_add),
            title: const Text('Enregistrer mon visage'),
            onTap: () async {
              Navigator.pop(context);
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => FaceRecognitionScreen(
                    isRegistration: true,
                    userId: widget.userId,
                  ),
                ),
              );
              if (result == true) {
                setState(() => _isRegistered = true);
                widget.onFaceRecognitionComplete?.call(true);
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.face),
            title: const Text('Vérifier mon visage'),
            onTap: () async {
              Navigator.pop(context);
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const FaceRecognitionScreen(
                    isRegistration: false,
                  ),
                ),
              );
              if (result != null && result['matched']) {
                widget.onFaceRecognitionComplete?.call(true);
              }
            },
          ),
        ],
      ),
    );
  }
}
