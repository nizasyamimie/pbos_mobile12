// lib/widgets/app_bar_with_logout.dart

import 'package:flutter/material.dart';
import '../../services/auth_service.dart';

class AppBarWithLogout extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? extraActions; // optional extra buttons

  const AppBarWithLogout({
    super.key,
    required this.title,
    this.extraActions,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(title),
      backgroundColor: Colors.blue.shade700,
      foregroundColor: Colors.white,
      actions: [
        ...?extraActions,
        IconButton(
          icon: const Icon(Icons.logout),
          onPressed: () => AppBarWithLogout.handleLogout(context),
        ),
      ],
    );
  }

static Future<void> handleLogout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await AuthService().logout();
      if (context.mounted) {
        Navigator.of(context).pushReplacementNamed('/');
      }
    }
  }

  // Required when implementing PreferredSizeWidget
  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}