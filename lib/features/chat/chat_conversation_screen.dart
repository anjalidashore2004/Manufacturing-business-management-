import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ChatConversationScreen extends StatefulWidget {
  final String receiverId;
  final String receiverName;

  const ChatConversationScreen({
    super.key,
    required this.receiverId,
    required this.receiverName,
  });

  @override
  State<ChatConversationScreen> createState() => _ChatConversationScreenState();
}

class _ChatConversationScreenState extends State<ChatConversationScreen> {
  final messageController = TextEditingController();
  final currentUser = FirebaseAuth.instance.currentUser;

  bool isSending = false;

  String get conversationId {
    final ids = [currentUser!.uid, widget.receiverId]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  CollectionReference<Map<String, dynamic>> get messagesRef => FirebaseFirestore.instance.collection('conversations').doc(conversationId).collection('messages');

  Future<void> sendMessage() async {
    final message = messageController.text.trim();

    if (message.isEmpty || currentUser == null || isSending) {
      return;
    }

    setState(() => isSending = true);

    final participants = [
      currentUser!.uid,
      widget.receiverId,
    ]..sort();

    try {
      final firestore = FirebaseFirestore.instance;

      final conversationRef = firestore.collection('conversations').doc(conversationId);

      final batch = firestore.batch();

      // Update conversation details.
      batch.set(
        conversationRef,
        {
          'participants': participants,
          'updatedAt': FieldValue.serverTimestamp(),
          'lastMessage': message,
        },
        SetOptions(merge: true),
      );

      // Create the chat message.
      final newMessage = messagesRef.doc();

      batch.set(newMessage, {
        'senderId': currentUser!.uid,
        'receiverId': widget.receiverId,
        'text': message,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Create a notification for the receiver.
      final senderName = currentUser!.displayName ?? currentUser!.email ?? 'User';

      final notificationRef = firestore.collection('users').doc(widget.receiverId).collection('notifications').doc();

      batch.set(notificationRef, {
        'type': 'chat_message',
        'title': 'New Chat Message',
        'message': '$senderName: $message',
        'senderId': currentUser!.uid,
        'senderName': senderName,
        'receiverId': widget.receiverId,
        'conversationId': conversationId,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Save conversation, message and notification together.
      await batch.commit();

      messageController.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Message failed: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isSending = false);
      }
    }
  }

  @override
  void dispose() {
    messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (currentUser == null) {
      return const Center(child: Text('Please login first.'));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Material(
          color: const Color(0xFFF4F6FA),
          child: Column(
            children: [
              // Chat header
              Container(
                padding: const EdgeInsets.all(16),
                color: Colors.white,
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.indigo,
                      child: Text(
                        widget.receiverName.isNotEmpty ? widget.receiverName[0].toUpperCase() : '?',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        widget.receiverName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.circle,
                      color: Colors.green,
                      size: 10,
                    ),
                    const SizedBox(width: 5),
                    const Text('Chat'),
                  ],
                ),
              ),

              const Divider(height: 1),

              // Real-time messages
              Expanded(
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: messagesRef.orderBy('createdAt', descending: true).snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const Center(
                        child: Text('Unable to load messages.'),
                      );
                    }

                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(),
                      );
                    }

                    final messages = snapshot.data?.docs ?? [];

                    if (messages.isEmpty) {
                      return const Center(
                        child: Text(
                          'Say Hi! Start your conversation.',
                        ),
                      );
                    }

                    return ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.all(16),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final data = messages[index].data();

                        final isMe = data['senderId'] == currentUser!.uid;

                        return Align(
                          alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                          child: Container(
                            constraints: const BoxConstraints(
                              maxWidth: 300,
                            ),
                            margin: const EdgeInsets.symmetric(
                              vertical: 5,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: isMe ? Colors.indigo : Colors.white,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              data['text'] ?? '',
                              style: TextStyle(
                                color: isMe ? Colors.white : Colors.black87,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),

              // Message input
              Container(
                padding: const EdgeInsets.all(12),
                color: Colors.white,
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: messageController,
                        minLines: 1,
                        maxLines: 4,
                        onSubmitted: (_) => sendMessage(),
                        decoration: InputDecoration(
                          hintText: 'Type a message...',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(25),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: isSending ? null : sendMessage,
                      icon: const Icon(
                        Icons.send,
                        color: Colors.indigo,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
