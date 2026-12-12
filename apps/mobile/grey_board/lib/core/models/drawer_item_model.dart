import 'package:flutter/widgets.dart';

/// Item model used by navigation drawer and desktop hybrid sidebar.
class DrawerItemModel {
  final String id;
  final String title;
  final IconData icon;
  final String route;
  final int? badgeCount;
  final bool isDestructive;

  const DrawerItemModel({
    required this.id,
    required this.title,
    required this.icon,
    required this.route,
    this.badgeCount,
    this.isDestructive = false,
  });
}
