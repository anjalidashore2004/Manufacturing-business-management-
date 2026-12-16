import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class TaskScreen extends StatefulWidget {
  const TaskScreen({super.key});

  @override
  State<TaskScreen> createState() => _TaskScreenState();
}

class _TaskScreenState extends State<TaskScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String? get _currentUserId => FirebaseAuth.instance.currentUser?.uid;

  String _selectedTab = 'Assigned to me';

  static const Color _primaryColor = Color(0xFF172554);

  Future<void> _updateTaskStatus(
    String taskId,
    String newStatus,
  ) async {
    try {
      final currentUserId = _currentUserId;

      if (currentUserId == null) {
        throw Exception('Please login again.');
      }

      final taskRef = _firestore.collection('tasks').doc(taskId);
      final taskSnapshot = await taskRef.get();

      if (!taskSnapshot.exists) {
        throw Exception('Task not found.');
      }

      final task = taskSnapshot.data();

      if (task == null) {
        throw Exception('Task data is unavailable.');
      }

      if (task['assignedTo'] != currentUserId) {
        throw Exception(
          'Only the assigned user can update this task.',
        );
      }

      final oldStatus = task['status']?.toString() ?? 'Pending';

      final batch = _firestore.batch();
      final updateData = <String, dynamic>{
        'status': newStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      };

// Save the actual completion time.
      if (newStatus == 'Completed') {
        updateData['completedAt'] = FieldValue.serverTimestamp();
      } else {
        // Remove an old completion time if the task is reopened.
        updateData['completedAt'] = FieldValue.delete();
      }

      batch.update(taskRef, updateData);

      // Notify the person who assigned the task.
      final assignedBy = task['assignedBy']?.toString();

      if (newStatus == 'Completed' && oldStatus != 'Completed' && assignedBy != null && assignedBy.isNotEmpty) {
        final notificationRef = _firestore.collection('users').doc(assignedBy).collection('notifications').doc();

        final assignedToName = task['assignedToName']?.toString() ?? 'User';

        final taskTitle = task['title']?.toString() ?? 'Untitled task';

        batch.set(notificationRef, {
          'type': 'task_completed',
          'title': 'Task Completed',
          'message': '$assignedToName completed: $taskTitle',
          'taskId': taskId,
          'taskTitle': taskTitle,
          'senderId': currentUserId,
          'senderName': assignedToName,
          'receiverId': assignedBy,
          'isRead': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Task status changed to $newStatus'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to update task status: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_currentUserId == null) {
      return const Center(
        child: Text('Please login to view tasks.'),
      );
    }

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
                      'Task Management',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Create, assign and track your tasks.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: _showCreateTaskDialog,
                icon: const Icon(Icons.add),
                label: const Text('Create Task'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _tabButton('Assigned to me'),
              _tabButton('Assigned by me'),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: _buildTaskList(),
          ),
        ],
      ),
    );
  }

  Widget _tabButton(String title) {
    final selected = _selectedTab == title;

    return OutlinedButton(
      onPressed: () {
        setState(() {
          _selectedTab = title;
        });
      },
      style: OutlinedButton.styleFrom(
        backgroundColor: selected ? _primaryColor : Colors.white,
        foregroundColor: selected ? Colors.white : Colors.black87,
        side: BorderSide(
          color: selected ? _primaryColor : Colors.grey.shade300,
        ),
      ),
      child: Text(title),
    );
  }

  Widget _buildTaskList() {
    final currentUserId = _currentUserId;

    if (currentUserId == null) {
      return const Center(
        child: Text('Please login to view tasks.'),
      );
    }

    final field = _selectedTab == 'Assigned to me' ? 'assignedTo' : 'assignedBy';

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore.collection('tasks').where(field, isEqualTo: currentUserId).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Error loading tasks: ${snapshot.error}',
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final tasks = snapshot.data?.docs ?? [];

        if (tasks.isEmpty) {
          return Center(
            child: Text(
              _selectedTab == 'Assigned to me' ? 'No tasks assigned to you yet.' : 'You have not assigned any tasks yet.',
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 15,
              ),
            ),
          );
        }

        return ListView.separated(
          itemCount: tasks.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final taskDocument = tasks[index];
            final data = taskDocument.data();

            final currentStatus = data['status']?.toString() ?? 'Pending';

            final title = data['title']?.toString() ?? 'Untitled task';

            final description = data['description']?.toString() ?? '';

            final priority = data['priority']?.toString() ?? 'Normal';

            final validStatus = [
              'Pending',
              'In Progress',
              'Completed',
            ].contains(currentStatus)
                ? currentStatus
                : 'Pending';

            return Card(
              elevation: 1,
              color: Colors.white,
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                title: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    '$description\n'
                    'Status: $currentStatus'
                    '  •  Priority: $priority',
                  ),
                ),
                isThreeLine: true,
                trailing: _selectedTab == 'Assigned to me'
                    ? DropdownButton<String>(
                        value: validStatus,
                        items: const [
                          DropdownMenuItem(
                            value: 'Pending',
                            child: Text('Pending'),
                          ),
                          DropdownMenuItem(
                            value: 'In Progress',
                            child: Text('In Progress'),
                          ),
                          DropdownMenuItem(
                            value: 'Completed',
                            child: Text('Completed'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null && value != currentStatus) {
                            _updateTaskStatus(
                              taskDocument.id,
                              value,
                            );
                          }
                        },
                      )
                    : Text(
                        currentStatus,
                        style: const TextStyle(
                          color: _primaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showCreateTaskDialog() async {
    final currentUserId = _currentUserId;

    if (currentUserId == null) {
      return;
    }

    final titleController = TextEditingController();
    final descriptionController = TextEditingController();

    String? selectedUserId;
    String selectedUserName = '';
    String priority = 'Normal';
    DateTime? dueDate;
    bool isSaving = false;

    try {
      final usersSnapshot = await _firestore.collection('users').get();

      if (!mounted) return;

      final users = usersSnapshot.docs.where((doc) => doc.id != currentUserId).toList();

      if (users.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No other registered users found.'),
          ),
        );
        return;
      }

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                title: const Text('Create New Task'),
                content: SizedBox(
                  width: 450,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(
                          controller: titleController,
                          decoration: const InputDecoration(
                            labelText: 'Task title',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: descriptionController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Description',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<String>(
                          initialValue: selectedUserId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Assign to user',
                            border: OutlineInputBorder(),
                          ),
                          items: users.map((user) {
                            final data = user.data();

                            final name = data['name']?.toString() ?? data['email']?.toString() ?? 'User';

                            return DropdownMenuItem<String>(
                              value: user.id,
                              child: Text(
                                name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                          onChanged: isSaving
                              ? null
                              : (value) {
                                  if (value == null) return;

                                  final selectedUser = users.firstWhere(
                                    (item) => item.id == value,
                                  );

                                  final data = selectedUser.data();

                                  setDialogState(() {
                                    selectedUserId = value;
                                    selectedUserName = data['name']?.toString() ?? data['email']?.toString() ?? 'User';
                                  });
                                },
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<String>(
                          initialValue: priority,
                          decoration: const InputDecoration(
                            labelText: 'Priority',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'Low',
                              child: Text('Low'),
                            ),
                            DropdownMenuItem(
                              value: 'Normal',
                              child: Text('Normal'),
                            ),
                            DropdownMenuItem(
                              value: 'High',
                              child: Text('High'),
                            ),
                          ],
                          onChanged: isSaving
                              ? null
                              : (value) {
                                  if (value != null) {
                                    setDialogState(() {
                                      priority = value;
                                    });
                                  }
                                },
                        ),
                        const SizedBox(height: 14),
                        OutlinedButton.icon(
                          onPressed: isSaving
                              ? null
                              : () async {
                                  final now = DateTime.now();

                                  final picked = await showDatePicker(
                                    context: context,
                                    initialDate: dueDate ?? now,
                                    firstDate: DateTime(
                                      now.year,
                                      now.month,
                                      now.day,
                                    ),
                                    lastDate: now.add(
                                      const Duration(days: 3650),
                                    ),
                                  );

                                  if (picked != null && context.mounted) {
                                    setDialogState(() {
                                      dueDate = picked;
                                    });
                                  }
                                },
                          icon: const Icon(
                            Icons.calendar_today,
                          ),
                          label: Text(
                            dueDate == null ? 'Select due date (optional)' : 'Due: ${dueDate!.day}/${dueDate!.month}/${dueDate!.year}',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: isSaving ? null : () => Navigator.pop(dialogContext),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed: isSaving
                        ? null
                        : () async {
                            final title = titleController.text.trim();

                            if (title.isEmpty || selectedUserId == null) {
                              ScaffoldMessenger.of(
                                dialogContext,
                              ).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Enter a task title and select a user.',
                                  ),
                                ),
                              );
                              return;
                            }

                            setDialogState(() {
                              isSaving = true;
                            });

                            try {
                              final currentUser = FirebaseAuth.instance.currentUser;

                              final assignedByName = currentUser?.displayName ?? currentUser?.email ?? 'User';

                              final taskRef = _firestore.collection('tasks').doc();

                              final notificationRef = _firestore.collection('users').doc(selectedUserId).collection('notifications').doc();

                              final batch = _firestore.batch();

                              batch.set(taskRef, {
                                'title': title,
                                'description': descriptionController.text.trim(),
                                'assignedTo': selectedUserId,
                                'assignedToName': selectedUserName,
                                'assignedBy': currentUserId,
                                'assignedByName': assignedByName,
                                'priority': priority,
                                'status': 'Pending',
                                'dueDate': dueDate == null ? null : Timestamp.fromDate(dueDate!),
                                'createdAt': FieldValue.serverTimestamp(),
                              });

                              batch.set(notificationRef, {
                                'type': 'task_assigned',
                                'title': 'New Task Assigned',
                                'message': '$assignedByName assigned you: $title',
                                'taskId': taskRef.id,
                                'taskTitle': title,
                                'senderId': currentUserId,
                                'senderName': assignedByName,
                                'receiverId': selectedUserId,
                                'isRead': false,
                                'createdAt': FieldValue.serverTimestamp(),
                              });

                              await batch.commit();

                              if (!mounted || !dialogContext.mounted) {
                                return;
                              }

                              Navigator.pop(dialogContext);

                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Task assigned successfully!',
                                  ),
                                ),
                              );
                            } catch (e) {
                              if (!dialogContext.mounted) return;

                              setDialogState(() {
                                isSaving = false;
                              });

                              ScaffoldMessenger.of(
                                dialogContext,
                              ).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Failed to assign task: $e',
                                  ),
                                ),
                              );
                            }
                          },
                    child: isSaving
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Assign Task'),
                  ),
                ],
              );
            },
          );
        },
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to load users: $e'),
        ),
      );
    } finally {
      titleController.dispose();
      descriptionController.dispose();
    }
  }
}
