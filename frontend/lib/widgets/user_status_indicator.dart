import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/socket_service.dart';

class UserStatusIndicator extends StatefulWidget {
  final String userId;
  final double size;
  final bool showText;
  final Color? onlineColor;
  final Color? offlineColor;
  final bool showBorder;
  final Color? borderColor;
  final double borderWidth;

  const UserStatusIndicator({
    Key? key,
    required this.userId,
    this.size = 12.0,
    this.showText = false,
    this.onlineColor,
    this.offlineColor,
    this.showBorder = true,
    this.borderColor,
    this.borderWidth = 2.0,
  }) : super(key: key);

  @override
  _UserStatusIndicatorState createState() => _UserStatusIndicatorState();
}

class _UserStatusIndicatorState extends State<UserStatusIndicator> {
  bool _isOnline = false;
  late final SocketService _socketService;
  late final StreamSubscription<Map<String, dynamic>>? _statusSubscription;

  @override
  void initState() {
    super.initState();
    _socketService = SocketService();
    _initStatus();
  }

  Future<void> _initStatus() async {
    // Check initial status
    final isOnline = await _socketService.isUserOnline(widget.userId);
    if (mounted) {
      setState(() {
        _isOnline = isOnline;
      });
    }

    // Listen for status updates
    _statusSubscription = _socketService.userStatusStream
        .where((data) => data['userId'] == widget.userId)
        .listen((data) {
      if (mounted) {
        setState(() {
          _isOnline = data['status'] == 'online';
        });
      }
    });
  }

  @override
  void dispose() {
    _statusSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    
    final onlineColor = widget.onlineColor ?? Colors.green;
    final offlineColor = widget.offlineColor ?? Colors.grey;
    final borderColor = widget.borderColor ?? (isLight ? Colors.white : Colors.black);
    
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            color: _isOnline ? onlineColor : offlineColor,
            shape: BoxShape.circle,
            border: widget.showBorder
                ? Border.all(
                    color: borderColor,
                    width: widget.borderWidth,
                  )
                : null,
            boxShadow: [
              if (widget.showBorder)
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 2.0,
                  offset: const Offset(0, 1),
                ),
            ],
          ),
        ),
        if (widget.showText) ...[
          const SizedBox(width: 8.0),
          Text(
            _isOnline ? 'En ligne' : 'Hors ligne',
            style: theme.textTheme.bodySmall?.copyWith(
              color: _isOnline ? onlineColor : offlineColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}

// Extension to easily add status indicator to any widget
extension UserStatusExtension on Widget {
  Widget withUserStatus({
    required String userId,
    double size = 12.0,
    bool showText = false,
    Color? onlineColor,
    Color? offlineColor,
    bool showBorder = true,
    Color? borderColor,
    double borderWidth = 2.0,
    double spacing = 4.0,
    MainAxisAlignment alignment = MainAxisAlignment.start,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: alignment,
      children: [
        this,
        SizedBox(width: spacing),
        UserStatusIndicator(
          userId: userId,
          size: size,
          showText: showText,
          onlineColor: onlineColor,
          offlineColor: offlineColor,
          showBorder: showBorder,
          borderColor: borderColor,
          borderWidth: borderWidth,
        ),
      ],
    );
  }
}
