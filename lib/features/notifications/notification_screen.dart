import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class NotificationScreen extends StatelessWidget {
  final ValueChanged<String>? onNavigate;

  const NotificationScreen({
    super.key,
    this.onNavigate,
  });

  Future<void> _markAllAsRead(
    BuildContext context,
    CollectionReference<Map<String, dynamic>> notificationsRef,
  ) async {
    try {
      final unread = await notificationsRef.where('isRead', isEqualTo: false).get();

      // Firestore batches support a maximum of 500 writes.
      for (var i = 0; i < unread.docs.length; i += 450) {
        final batch = FirebaseFirestore.instance.batch();
        final end = (i + 450 < unread.docs.length) ? i + 450 : unread.docs.length;

        for (var j = i; j < end; j++) {
          batch.update(unread.docs[j].reference, {
            'isRead': true,
          });
        }

        await batch.commit();
      }

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All notifications marked as read.'),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to mark notifications: $e'),
        ),
      );
    }
  }

  Future<void> _markOneAsRead(
    BuildContext context,
    DocumentReference<Map<String, dynamic>> document,
  ) async {
    try {
      await document.update({
        'isRead': true,
      });
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to update notification: $e'),
        ),
      );
    }
  }

  IconData _getNotificationIcon(String type) {
    switch (type) {
      case 'task_completed':
        return Icons.task_alt;
      case 'task_assigned':
        return Icons.assignment;
      case 'chat_message':
        return Icons.chat;
      default:
        return Icons.notifications;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Center(
        child: Text('Please login to view notifications.'),
      );
    }

    final notificationsRef = FirebaseFirestore.instance.collection('users').doc(user.uid).collection('notifications');

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Notifications',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF172554),
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'All your chat and task notifications.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => _markAllAsRead(
                  context,
                  notificationsRef,
                ),
                icon: const Icon(Icons.done_all),
                label: const Text('Mark all read'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: notificationsRef.orderBy('createdAt', descending: true).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Unable to load notifications: ${snapshot.error}',
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final docs = snapshot.data?.docs ?? [];

                if (docs.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.notifications_none,
                          size: 56,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'No notifications yet',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data();

                    final type = data['type']?.toString() ?? 'general';
                    final title = data['title']?.toString() ?? 'Notification';
                    final message = data['message']?.toString() ?? '';
                    final isRead = data['isRead'] == true;

                    final notificationIcon = _getNotificationIcon(type);

                    return Card(
                      elevation: 1,
                      color: isRead ? Colors.white : const Color(0xFFEFF4FF),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFF172554).withValues(
                            alpha: 0.1,
                          ),
                          child: Icon(
                            notificationIcon,
                            color: const Color(0xFF172554),
                          ),
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                style: TextStyle(
                                  fontWeight: isRead ? FontWeight.w500 : FontWeight.bold,
                                ),
                              ),
                            ),
                            if (!isRead)
                              const CircleAvatar(
                                radius: 5,
                                backgroundColor: Colors.blue,
                              ),
                          ],
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(message),
                        ),
                        trailing: IconButton(
                          tooltip: isRead ? 'Already read' : 'Mark as read',
                          icon: Icon(
                            isRead ? Icons.check_circle_outline : Icons.mark_email_read_outlined,
                          ),
                          onPressed: isRead
                              ? null
                              : () => _markOneAsRead(
                                    context,
                                    doc.reference,
                                  ),
                        ),
                        onTap: () async {
                          if (!isRead) {
                            await _markOneAsRead(
                              context,
                              doc.reference,
                            );
                          }

                          if (!context.mounted) return;

                          if (type.startsWith('task_')) {
                            onNavigate?.call('Tasks');
                          } else if (type == 'chat_message') {
                            onNavigate?.call('Live Chat');
                          }
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
