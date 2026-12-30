import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/notifications_provider.dart';
import '../screens/notifications_screen.dart';

/// Biểu tượng chuông có huy hiệu số thông báo chưa đọc.
class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) {
    final unread = context.watch<NotificationsProvider>().unread;

    return IconButton(
      tooltip: 'Thông báo',
      onPressed: () => Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const NotificationsScreen())),
      icon: Badge(
        label: Text('$unread'),
        isLabelVisible: unread > 0,
        child: Icon(Icons.notifications_outlined, color: color),
      ),
    );
  }
}
