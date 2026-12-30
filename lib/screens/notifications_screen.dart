import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/notifications_provider.dart';
import '../theme.dart';

String _timeText(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(t.hour)}:${two(t.minute)} ${two(t.day)}/${two(t.month)}';
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final Set<int> _fresh; // thông báo chưa đọc lúc mở màn hình

  @override
  void initState() {
    super.initState();
    final provider = context.read<NotificationsProvider>();
    _fresh = provider.items.where((n) => !n.read).map((n) => n.id).toSet();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) provider.markAllRead();
    });
  }

  @override
  Widget build(BuildContext context) {
    final items = context.watch<NotificationsProvider>().items;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Thông báo'),
        actions: [
          if (items.isNotEmpty)
            IconButton(
              tooltip: 'Xóa tất cả',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => context.read<NotificationsProvider>().clear(),
            ),
        ],
      ),
      body: items.isEmpty
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('🔔', style: TextStyle(fontSize: 56)),
                  SizedBox(height: 8),
                  Text(
                    'Chưa có thông báo nào',
                    style: TextStyle(fontSize: 16, color: AppColors.muted),
                  ),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final n = items[i];
                final highlight = !n.read || _fresh.contains(n.id);
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: highlight ? AppColors.cream : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: highlight ? AppColors.brown : AppColors.line,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.notifications_active_outlined,
                        color: AppColors.brown,
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              n.message,
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.text,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _timeText(n.time),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
