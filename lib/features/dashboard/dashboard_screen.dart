import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/constants/app_constants.dart';

class DashboardScreen extends StatelessWidget {
  final String role;

  const DashboardScreen({
    super.key,
    required this.role,
  });

  bool get isAdmin => role == 'admin';

  static const Color navy = AppConstants.primaryColor;
  static const Color background = AppConstants.backgroundColor;
  static const Color muted = Color(0xFF718096);

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final userId = user?.uid;

    final userName = user?.displayName?.trim().isNotEmpty == true ? user!.displayName! : (user?.email?.split('@').first ?? 'User');

    if (userId == null) {
      return const Center(
        child: Text('Please login to view dashboard.'),
      );
    }

    return Container(
      color: background,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isMobile = constraints.maxWidth < 600;

          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 14 : 28,
              vertical: isMobile ? 16 : 24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildWelcomeSection(userName),
                const SizedBox(height: 28),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _sectionTitle('Task Overview'),
                    _liveIndicator(),
                  ],
                ),
                const SizedBox(height: 16),
                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: isAdmin ? FirebaseFirestore.instance.collection('tasks').snapshots() : FirebaseFirestore.instance.collection('tasks').where('assignedTo', isEqualTo: userId).snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return _errorCard();
                    }

                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const SizedBox(
                        height: 180,
                        child: Center(
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }

                    final tasks = snapshot.data?.docs ?? [];

                    final totalTasks = tasks.length;

                    final pendingTasks = tasks.where((task) {
                      return task.data()['status'] == 'Pending';
                    }).length;

                    final inProgressTasks = tasks.where((task) {
                      return task.data()['status'] == 'In Progress';
                    }).length;

                    final completedTasks = tasks.where((task) {
                      return task.data()['status'] == 'Completed';
                    }).length;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LayoutBuilder(
                          builder: (context, cardConstraints) {
                            final width = cardConstraints.maxWidth;

                            final columns = width >= 1050
                                ? 4
                                : width >= 600
                                    ? 2
                                    : 1;

                            final cardWidth = (width - (columns - 1) * 14) / columns;

                            return Wrap(
                              spacing: 14,
                              runSpacing: 14,
                              children: [
                                SizedBox(
                                  width: cardWidth,
                                  child: _SummaryCard(
                                    title: isAdmin ? 'Total Tasks' : 'Total Assigned',
                                    value: totalTasks.toString(),
                                    icon: Icons.assignment_outlined,
                                    color: const Color(0xFF3975D7),
                                    backgroundColor: const Color(0xFFEDF3FF),
                                  ),
                                ),
                                SizedBox(
                                  width: cardWidth,
                                  child: _SummaryCard(
                                    title: 'Pending Tasks',
                                    value: pendingTasks.toString(),
                                    icon: Icons.schedule_outlined,
                                    color: const Color(0xFFE59A2F),
                                    backgroundColor: const Color(0xFFFFF6E8),
                                  ),
                                ),
                                SizedBox(
                                  width: cardWidth,
                                  child: _SummaryCard(
                                    title: 'In Progress',
                                    value: inProgressTasks.toString(),
                                    icon: Icons.autorenew,
                                    color: const Color(0xFF895BC6),
                                    backgroundColor: const Color(0xFFF4EEFC),
                                  ),
                                ),
                                SizedBox(
                                  width: cardWidth,
                                  child: _SummaryCard(
                                    title: 'Completed',
                                    value: completedTasks.toString(),
                                    icon: Icons.check_circle_outline,
                                    color: const Color(0xFF24966A),
                                    backgroundColor: const Color(0xFFEAF7F0),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 30),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _sectionTitle('Recent Tasks'),
                            Text(
                              '${tasks.length} total tasks',
                              style: const TextStyle(
                                color: muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (tasks.isEmpty) _emptyTasks() else _buildRecentTasks(tasks),
                      ],
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildWelcomeSection(String userName) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 450;

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 25,
          ),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF142B4A),
                Color(0xFF244D79),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: navy.withValues(alpha: 0.12),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'MANUFACTURING WORKSPACE',
                      style: TextStyle(
                        color: Color(0xFFB8C9DF),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Hello, $userName!',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isAdmin ? 'Here is your business overview for today.' : 'Here is your personal work overview for today.',
                      style: const TextStyle(
                        color: Color(0xFFD2DCE9),
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Row(
                      children: [
                        Icon(
                          Icons.verified_user_outlined,
                          color: Color(0xFFB8C9DF),
                          size: 15,
                        ),
                        SizedBox(width: 7),
                        Text(
                          'Your workspace is active',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (!isNarrow) ...[
                const SizedBox(width: 12),
                Container(
                  height: 76,
                  width: 76,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(
                    Icons.factory_outlined,
                    color: Color(0xFFB8C9DF),
                    size: 43,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: navy,
      ),
    );
  }

  Widget _liveIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF7F0),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.circle,
            size: 7,
            color: Color(0xFF24966A),
          ),
          SizedBox(width: 6),
          Text(
            'Live data',
            style: TextStyle(
              color: Color(0xFF24966A),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE8EDF4)),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.error_outline,
            color: Colors.red,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Unable to load task information. '
              'Please check your Firestore permissions.',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyTasks() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 42),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE8EDF4)),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.assignment_outlined,
            size: 42,
            color: Color(0xFF9AA8BA),
          ),
          SizedBox(height: 12),
          Text(
            'No tasks assigned yet',
            style: TextStyle(
              color: navy,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Your assigned tasks will appear here.',
            style: TextStyle(
              color: muted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentTasks(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> tasks,
  ) {
    final recentTasks = tasks.toList();

    recentTasks.sort((a, b) {
      final dateA = a.data()['createdAt'];
      final dateB = b.data()['createdAt'];

      final timeA = dateA is Timestamp ? dateA.millisecondsSinceEpoch : 0;

      final timeB = dateB is Timestamp ? dateB.millisecondsSinceEpoch : 0;

      return timeB.compareTo(timeA);
    });

    final displayedTasks = recentTasks.take(5).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 600;

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE8EDF4)),
          ),
          child: Column(
            children: [
              if (!isMobile)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  decoration: const BoxDecoration(
                    color: Color(0xFFF8FAFD),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(12),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Expanded(
                        flex: 5,
                        child: Text(
                          'TASK DETAILS',
                          style: TextStyle(
                            color: muted,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'PRIORITY',
                          style: TextStyle(
                            color: muted,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'STATUS',
                          style: TextStyle(
                            color: muted,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              for (int i = 0; i < displayedTasks.length; i++) ...[
                _RecentTaskTile(
                  data: displayedTasks[i].data(),
                  isMobile: isMobile,
                ),
                if (i != displayedTasks.length - 1)
                  const Divider(
                    height: 1,
                    color: Color(0xFFEDF0F5),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final Color backgroundColor;

  const _SummaryCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFE8EDF4),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: color,
              size: 23,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    color: DashboardScreen.navy,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: DashboardScreen.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentTaskTile extends StatelessWidget {
  final Map<String, dynamic> data;
  final bool isMobile;

  const _RecentTaskTile({
    required this.data,
    required this.isMobile,
  });

  @override
  Widget build(BuildContext context) {
    final title = data['title']?.toString() ?? 'Untitled task';
    final description = data['description']?.toString() ?? '';
    final status = data['status']?.toString() ?? 'Pending';
    final priority = data['priority']?.toString() ?? 'Normal';
    final dueDate = data['dueDate'];

    String dueDateText = 'No due date';

    if (dueDate is Timestamp) {
      final date = dueDate.toDate();
      dueDateText = '${date.day}/${date.month}/${date.year}';
    }

    Color statusColor;

    switch (status) {
      case 'Completed':
        statusColor = const Color(0xFF24966A);
        break;
      case 'In Progress':
        statusColor = const Color(0xFF895BC6);
        break;
      default:
        statusColor = const Color(0xFFE59A2F);
    }

    final priorityColor = priority == 'High'
        ? const Color(0xFFDC2626)
        : priority == 'Low'
            ? const Color(0xFF24966A)
            : const Color(0xFF718096);

    if (isMobile) {
      return Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDF3FF),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(
                    Icons.assignment_outlined,
                    size: 19,
                    color: Color(0xFF3975D7),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: DashboardScreen.navy,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            if (description.isNotEmpty) ...[
              const SizedBox(height: 9),
              Text(
                description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: DashboardScreen.muted,
                  fontSize: 11,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _TaskLabel(
                  label: 'Due: $dueDateText',
                  color: DashboardScreen.muted,
                ),
                _TaskLabel(
                  label: priority,
                  color: priorityColor,
                ),
                _TaskLabel(
                  label: status,
                  color: statusColor,
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 13,
      ),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDF3FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.assignment_outlined,
                    size: 18,
                    color: Color(0xFF3975D7),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: DashboardScreen.navy,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        description.isEmpty ? 'Due: $dueDateText' : '$description · Due: $dueDateText',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: DashboardScreen.muted,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              priority,
              style: TextStyle(
                color: priorityColor,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerLeft,
              child: _TaskLabel(
                label: status,
                color: statusColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TaskLabel extends StatelessWidget {
  final String label;
  final Color color;

  const _TaskLabel({
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
