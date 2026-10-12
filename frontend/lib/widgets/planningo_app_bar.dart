import 'package:flutter/material.dart';
import 'catalyst_navigation.dart';

class CatalystAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;
  final bool centerTitle;

  const CatalystAppBar({
    Key? key,
    required this.title,
    this.actions,
    this.centerTitle = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppBar(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      foregroundColor: theme.colorScheme.primary,
      elevation: 0,
      scrolledUnderElevation: 1,
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.titleLarge?.copyWith(
          color: const Color(0xFF123B5C),
          fontWeight: FontWeight.w700,
        ),
      ),
      iconTheme: const IconThemeData(color: Color(0xFF123B5C)),
      centerTitle: centerTitle,
      automaticallyImplyLeading: true,
      actions: [CatalystNavigation.menuButton(), ...?actions],
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: Divider(height: 1, thickness: 1, color: Color(0xFFE6ECF2)),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 1);
}
