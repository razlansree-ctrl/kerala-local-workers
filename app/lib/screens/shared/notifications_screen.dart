import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../models/app_notification.dart';
import '../../services/notification_service.dart';
import '../../widgets/common.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, required this.uid, required this.languageCode});
  final String uid;
  final String languageCode;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  IconData _iconFor(String type) {
    switch (type) {
      case 'newJob':
        return Icons.work_rounded;
      case 'response':
        return Icons.forum_rounded;
      case 'chosen':
        return Icons.verified_rounded;
      case 'completed':
        return Icons.task_alt_rounded;
      case 'review':
        return Icons.star_rounded;
      case 'enquiry':
        return Icons.message_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  Color _tintFor(String type) {
    switch (type) {
      case 'newJob':
        return const Color(0xFF2E9B5B);
      case 'chosen':
      case 'completed':
        return AppColors.primary;
      case 'response':
      case 'enquiry':
        return const Color(0xFF3B78C3);
      case 'review':
        return AppColors.warning;
      default:
        return const Color(0xFFE0A526);
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = widget.languageCode;
    return Scaffold(
      appBar: AppBar(
        title: Text(t(code, 'notifications')),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              onPressed: () async {
                await NotificationService.markAllRead(widget.uid);
                if (mounted) setState(() {});
              },
              child: Text(t(code, 'markAllRead')),
            ),
          ),
        ],
      ),
      body: StreamBuilder<List<AppNotification>>(
        stream: NotificationService.inboxStream(widget.uid),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snap.data ?? [];
          if (items.isEmpty) {
            return PremiumEmptyState(
              title: t(code, 'noNotificationsTitle'),
              hint: t(code, 'noNotificationsHint'),
              icon: Icons.notifications_none_rounded,
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: items.length,
            itemBuilder: (context, i) {
              final n = items[i];
              final tint = _tintFor(n.type);
              return KlwCard(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                color: n.read ? AppColors.white : AppColors.mintSoft,
                onTap: () async {
                  if (!n.read) await NotificationService.markRead(n.id);
                },
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: tint.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(_iconFor(n.type), color: tint, size: 23),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  n.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: n.read ? FontWeight.w600 : FontWeight.w800,
                                    fontSize: 15.5,
                                  ),
                                ),
                              ),
                              if (!n.read)
                                Container(
                                  width: 8,
                                  height: 8,
                                  margin: const EdgeInsets.only(left: 6),
                                  decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                                ),
                              const SizedBox(width: 6),
                              Text(
                                formatDateTime(n.createdAt, code),
                                style: const TextStyle(color: AppColors.textMuted, fontSize: 11.5),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            n.body,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: AppColors.textMuted, fontSize: 13.5, height: 1.35),
                          ),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(left: 4, top: 12),
                      child: Icon(Icons.chevron_right_rounded, color: AppColors.textMuted, size: 20),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
