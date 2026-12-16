import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'chat_conversation_screen.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _messageSubscription;

  final Set<String> _seenMessageIds = {};

  bool _firstSnapshot = true;
  bool _showingError = false;

  static const Color _primaryColor = Color(0xFF172554);

  @override
  void initState() {
    super.initState();
    _listenForMessages();
  }

  void _listenForMessages() {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    _messageSubscription = FirebaseFirestore.instance.collectionGroup('messages').where('receiverId', isEqualTo: user.uid).snapshots().listen(
      (snapshot) {
        if (!mounted) return;

        _showingError = false;

        // Ignore old messages when the listener first connects.
        if (_firstSnapshot) {
          for (final doc in snapshot.docs) {
            _seenMessageIds.add(doc.id);
          }

          _firstSnapshot = false;
          debugPrint('Chat notification listener connected.');
          return;
        }

        // Display popup only for newly received messages.
        for (final change in snapshot.docChanges) {
          if (change.type != DocumentChangeType.added) {
            continue;
          }

          final messageId = change.doc.id;

          if (!_seenMessageIds.add(messageId)) {
            continue;
          }

          final data = change.doc.data();

          if (data != null) {
            _showMessagePopup(data);
          }
        }
      },
      onError: (error) {
        debugPrint('CHAT NOTIFICATION LISTENER ERROR: $error');

        if (!mounted || _showingError) return;

        _showingError = true;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Chat notification error: $error'),
            duration: const Duration(seconds: 8),
            backgroundColor: Colors.red,
          ),
        );
      },
    );
  }

  Future<void> _showMessagePopup(
    Map<String, dynamic> data,
  ) async {
    if (!mounted) return;

    final senderId = data['senderId']?.toString() ?? '';
    final message = data['text']?.toString() ?? '';

    if (senderId.isEmpty) return;

    String senderName = 'New message';

    try {
      final sender = await FirebaseFirestore.instance.collection('users').doc(senderId).get();

      final senderData = sender.data();

      senderName = senderData?['name']?.toString() ?? senderData?['email']?.toString() ?? 'New message';
    } catch (error) {
      debugPrint('Sender name error: $error');
    }

    if (!mounted) return;

    debugPrint('INCOMING CHAT MESSAGE: $senderName: $message');

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
          backgroundColor: const Color(0xFF202B50),
          content: Row(
            children: [
              const Icon(
                Icons.notifications_active,
                color: Colors.white,
                size: 25,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'New message from $senderName',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      message.isEmpty ? 'New message received' : message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
  }

  @override
  void dispose() {
    _messageSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return const Center(
        child: Text('Please login to access chat.'),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Live Chat',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: _primaryColor,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Connect and chat with other team members.',
            style: TextStyle(
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance.collection('users').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Unable to load users: ${snapshot.error}',
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final users = snapshot.data?.docs
                        .where(
                          (doc) => doc.id != currentUser.uid,
                        )
                        .toList() ??
                    [];

                if (users.isEmpty) {
                  return const Center(
                    child: Text(
                      'No other users found. Register another account to test chat.',
                      textAlign: TextAlign.center,
                    ),
                  );
                }

                return ListView.separated(
                  itemCount: users.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final userDocument = users[index];
                    final userData = userDocument.data();

                    final name = userData['name']?.toString() ?? userData['email']?.toString() ?? 'Unknown User';

                    final email = userData['email']?.toString() ?? '';

                    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '?';

                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: _primaryColor,
                        child: Text(
                          initial,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(
                        name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(email),
                      trailing: const Icon(
                        Icons.chat_outlined,
                        color: _primaryColor,
                      ),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => ChatConversationScreen(
                              receiverId: userDocument.id,
                              receiverName: name,
                            ),
                          ),
                        );
                      },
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
