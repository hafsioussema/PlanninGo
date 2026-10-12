import 'package:flutter/material.dart';

/// Shared mobile navigation entry point for Catalyst pages.
class CatalystNavigation {
  CatalystNavigation._();

  static VoidCallback? onOpenDrawer;

  static Widget menuButton({
    Color color = const Color(0xFF123B5C),
  }) {
    final callback = onOpenDrawer;
    if (callback == null) return const SizedBox.shrink();

    return IconButton(
      tooltip: 'Open navigation menu',
      onPressed: callback,
      icon: Icon(Icons.menu_rounded, color: color, size: 23),
    );
  }
}
