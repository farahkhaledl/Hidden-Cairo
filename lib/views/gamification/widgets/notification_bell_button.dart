import 'package:flutter/material.dart';

import '../../../controllers/gamification_scope.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/hc_colors.dart';

/// Drop-in AppBar notification bell with a live unread count badge.
///
/// Designed so Member 2 can place `const NotificationBellButton()` directly in
/// the Home screen `AppBar.actions`.
class NotificationBellButton extends StatelessWidget {
  const NotificationBellButton({super.key});

  @override
  Widget build(BuildContext context) {
    final unread = context.unreadNotificationCount;
    return IconButton(
      tooltip: 'Notifications',
      onPressed: () =>
          Navigator.of(context).pushNamed(AppRoutes.notifications),
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          const Icon(Icons.notifications_outlined, color: HcColors.goldLight),
          if (unread > 0)
            Positioned(
              right: -4,
              top: -4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                decoration: BoxDecoration(
                  color: HcColors.gold,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: HcColors.plumDeep, width: 1.5),
                ),
                alignment: Alignment.center,
                child: Text(
                  unread > 99 ? '99+' : '$unread',
                  style: const TextStyle(
                    color: HcColors.plumDeep,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

