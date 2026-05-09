// screens/notification_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/app_theme.dart';
import '../../models/notification_model.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      if (auth.user != null) {
        context.read<NotificationProvider>().listenToNotifications(auth.user!.uid);
      }
    });
  }

  void _markAllRead() {
    final auth = context.read<AuthProvider>();
    if (auth.user != null) {
      context.read<NotificationProvider>().markAllAsRead(auth.user!.uid);
    }
  }

  void _markRead(String id) {
    context.read<NotificationProvider>().markAsRead(id);
  }

  void _delete(String id) {
    context.read<NotificationProvider>().deleteNotification(id);
  }

  @override
  Widget build(BuildContext context) {
    final notificationProvider = context.watch<NotificationProvider>();
    final notifications = notificationProvider.notifications;
    final unreadCount = notificationProvider.unreadCount;

    final unread = notifications.where((n) => !n.isRead).toList();
    final read = notifications.where((n) => n.isRead).toList();

    return Scaffold(
      backgroundColor: AppTheme.backgroundGray,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.white,
        title: Row(
          children: [
            const Text(
              'Notifications',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            if (unreadCount > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$unreadCount',
                  style: const TextStyle(
                    color: AppTheme.primaryGreen,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (unreadCount > 0)
            TextButton(
              onPressed: _markAllRead,
              child: const Text(
                'Mark all read',
                style: TextStyle(color: Colors.white, fontSize: 13),
              ),
            ),
        ],
      ),
      body: notificationProvider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : notifications.isEmpty
          ? const _EmptyState()
          : ListView(
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          if (unread.isNotEmpty) ...[
            _SectionHeader(label: 'New', count: unread.length),
            ...unread.map((n) => _NotifTile(
              item: n,
              onTap: () => _markRead(n.id),
              onDelete: () => _delete(n.id),
            )),
          ],
          if (read.isNotEmpty) ...[
            _SectionHeader(label: 'Earlier'),
            ...read.map((n) => _NotifTile(
              item: n,
              onTap: () {},
              onDelete: () => _delete(n.id),
            )),
          ],
        ],
      ),
    );
  }
}

// Helper widgets (updated to use NotificationModel)

class _NotifTile extends StatelessWidget {
  final NotificationModel item;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _NotifTile({
    required this.item,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: Key(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: Colors.red.shade400,
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      onDismissed: (_) => onDelete(),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: item.isRead
                ? Colors.white
                : AppTheme.primaryGreen.withOpacity(0.05),
            borderRadius: BorderRadius.circular(14),
            border: item.isRead
                ? null
                : Border.all(color: AppTheme.primaryGreen.withOpacity(0.2)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ListTile(
            contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            leading: _NotifIcon(type: item.type),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    item.title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: item.isRead ? FontWeight.w500 : FontWeight.w700,
                    ),
                  ),
                ),
                if (!item.isRead)
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppTheme.primaryGreen,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 2),
                Text(
                  item.body,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  _timeAgo(item.createdAt),
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade400),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _timeAgo(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    return '${diff.inDays} days ago';
  }
}

class _NotifIcon extends StatelessWidget {
  final NotificationType type;

  const _NotifIcon({required this.type});

  @override
  Widget build(BuildContext context) {
    IconData icon;
    Color bg;
    Color fg;

    switch (type) {
      case NotificationType.eventReminder:
        icon = Icons.alarm;
        bg = Colors.orange.shade50;
        fg = Colors.orange.shade700;
        break;
      case NotificationType.eventJoined:
        icon = Icons.volunteer_activism;
        bg = AppTheme.primaryGreen.withOpacity(0.1);
        fg = AppTheme.primaryGreen;
        break;
      case NotificationType.volunteerJoined:
        icon = Icons.person_add;
        bg = Colors.green.shade50;
        fg = Colors.green.shade700;
        break;
      case NotificationType.volunteerLeft:
        icon = Icons.person_remove;
        bg = Colors.orange.shade50;
        fg = Colors.orange.shade700;
        break;
      case NotificationType.eventUpdate:
        icon = Icons.update;
        bg = Colors.purple.shade50;
        fg = Colors.purple.shade700;
        break;
      case NotificationType.eventFull:
        icon = Icons.group_off;
        bg = Colors.red.shade50;
        fg = Colors.red.shade700;
        break;
      case NotificationType.eventCompleted:
        icon = Icons.celebration;
        bg = Colors.teal.shade50;
        fg = Colors.teal.shade700;
        break;
      case NotificationType.eventCancelled:
        icon = Icons.cancel;
        bg = Colors.red.shade50;
        fg = Colors.red.shade700;
        break;
    }

    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Icon(icon, color: fg, size: 22),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String label;
  final int? count;

  const _SectionHeader({required this.label, this.count});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Text(
        count != null ? '$label ($count)' : label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Colors.grey.shade500,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppTheme.primaryGreen.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.notifications_none,
                size: 40, color: AppTheme.primaryGreen),
          ),
          const SizedBox(height: 20),
          const Text(
            'All caught up!',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            'No notifications yet. We\'ll let you\nknow when something happens.',
            style: TextStyle(color: Colors.grey.shade500, fontSize: 14),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}