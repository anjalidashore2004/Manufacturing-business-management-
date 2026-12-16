import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ReportsScreen extends StatefulWidget {
  final String role;

  const ReportsScreen({
    super.key,
    required this.role,
  });

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DateTimeRange? _selectedRange;

  static const Color navy = Color(0xFF142B4A);
  static const Color blue = Color(0xFF2563EB);
  static const Color background = Color(0xFFF5F7FB);
  static const Color borderColor = Color(0xFFE8EDF4);
  static const Color textGrey = Color(0xFF718096);

  static const Color pendingColor = Color(0xFFF59E0B);
  static const Color progressColor = Color(0xFF6366F1);
  static const Color completedColor = Color(0xFF16A34A);

  bool get isAdmin => widget.role == 'admin';

  String _dateLabel() {
    if (_selectedRange == null) return 'All time';

    final start = _selectedRange!.start;
    final end = _selectedRange!.end;

    return '${start.day}/${start.month}/${start.year} - '
        '${end.day}/${end.month}/${end.year}';
  }

  Future<void> _selectDateRange() async {
    final now = DateTime.now();

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1),
      initialDateRange: _selectedRange,
    );

    if (picked != null && mounted) {
      setState(() {
        _selectedRange = picked;
      });
    }
  }

  bool _isWithinRange(Map<String, dynamic> data) {
    if (_selectedRange == null) return true;

    final createdAt = data['createdAt'];

    if (createdAt is! Timestamp) return false;

    final date = createdAt.toDate();

    final start = DateTime(
      _selectedRange!.start.year,
      _selectedRange!.start.month,
      _selectedRange!.start.day,
    );

    final end = DateTime(
      _selectedRange!.end.year,
      _selectedRange!.end.month,
      _selectedRange!.end.day,
      23,
      59,
      59,
      999,
    );

    return !date.isBefore(start) && !date.isAfter(end);
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: borderColor),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.025),
          blurRadius: 12,
          offset: const Offset(0, 3),
        ),
      ],
    );
  }

  Widget _sectionHeading(
    String title,
    String subtitle,
    IconData icon,
  ) {
    return Row(
      children: [
        Container(
          height: 38,
          width: 38,
          decoration: BoxDecoration(
            color: const Color(0xFFEDF3FF),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            color: blue,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: navy,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  color: textGrey,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // VERTICAL BAR
  Widget _verticalBar({
    required String label,
    required int count,
    required int maximum,
    required Color color,
    double maxHeight = 75,
  }) {
    final ratio = maximum == 0 ? 0.0 : count / maximum;

    final double barHeight = count == 0 ? 3.0 : math.max(7.0, maxHeight * ratio).toDouble();

    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            '$count',
            style: const TextStyle(
              color: navy,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: maxHeight,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 500),
                width: 30,
                height: barHeight,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(7),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 9),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // GROUP TASKS BY EMPLOYEE
  Map<String, Map<String, dynamic>> _groupEmployeeTasks(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> tasks,
  ) {
    final Map<String, Map<String, dynamic>> groups = {};

    for (final doc in tasks) {
      final data = doc.data();

      final employeeId = data['assignedTo']?.toString() ?? '';

      final groupId = employeeId.isEmpty ? 'unknown_employee' : employeeId;

      final employeeName = data['assignedToName']?.toString() ?? data['employeeName']?.toString() ?? 'Unknown employee';

      groups.putIfAbsent(
        groupId,
        () => {
          'id': employeeId,
          'name': employeeName,
          'total': 0,
          'pending': 0,
          'inProgress': 0,
          'completed': 0,
          'taskDocs': <QueryDocumentSnapshot<Map<String, dynamic>>>[],
        },
      );

      final employee = groups[groupId]!;

      employee['total'] = (employee['total'] as int) + 1;

      final taskDocs = employee['taskDocs'] as List<QueryDocumentSnapshot<Map<String, dynamic>>>;

      taskDocs.add(doc);

      final status = data['status']?.toString() ?? 'Pending';

      if (status == 'Pending') {
        employee['pending'] = (employee['pending'] as int) + 1;
      } else if (status == 'In Progress') {
        employee['inProgress'] = (employee['inProgress'] as int) + 1;
      } else if (status == 'Completed') {
        employee['completed'] = (employee['completed'] as int) + 1;
      }
    }

    return groups;
  }

  // DATE FORMATTING
  String _formatDate(dynamic value) {
    if (value is Timestamp) {
      final date = value.toDate();

      return '${date.day}/${date.month}/${date.year}';
    }

    if (value is DateTime) {
      return '${value.day}/${value.month}/${value.year}';
    }

    return 'Not set';
  }

  // TASK STATUS BADGE
  Widget _statusBadge(String status) {
    final color = status == 'Completed'
        ? completedColor
        : status == 'In Progress'
            ? progressColor
            : pendingColor;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // OPEN EMPLOYEE TASK LIST
  Future<void> _showEmployeeTasks(
    Map<String, dynamic> employee,
  ) async {
    final name = employee['name'] as String;

    final taskDocs = employee['taskDocs'] as List<QueryDocumentSnapshot<Map<String, dynamic>>>;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          insetPadding: const EdgeInsets.all(20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: SizedBox(
            width: 650,
            height: 550,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 12, 14),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: const Color(0xFFEAF0FF),
                        child: Text(
                          name.isNotEmpty ? name[0].toUpperCase() : '?',
                          style: const TextStyle(
                            color: blue,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(
                                color: navy,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${taskDocs.length} assigned tasks',
                              style: const TextStyle(
                                color: textGrey,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          Navigator.pop(dialogContext);
                        },
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: taskDocs.isEmpty
                      ? const Center(
                          child: Text('No tasks found.'),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: taskDocs.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final data = taskDocs[index].data();

                            final title = data['title']?.toString() ?? 'Untitled task';

                            final description = data['description']?.toString() ?? '';

                            final status = data['status']?.toString() ?? 'Pending';

                            final priority = data['priority']?.toString() ?? 'Normal';

                            final dueDate = _formatDate(data['dueDate']);

                            final completedAt = data['completedAt'] == null ? null : _formatDate(data['completedAt']);

                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: borderColor,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          title,
                                          style: const TextStyle(
                                            color: navy,
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      _statusBadge(status),
                                    ],
                                  ),
                                  if (description.isNotEmpty) ...[
                                    const SizedBox(height: 7),
                                    Text(
                                      description,
                                      style: const TextStyle(
                                        color: textGrey,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 16,
                                    runSpacing: 8,
                                    children: [
                                      Text(
                                        'Priority: $priority',
                                        style: const TextStyle(
                                          color: textGrey,
                                          fontSize: 11,
                                        ),
                                      ),
                                      Text(
                                        'Due date: $dueDate',
                                        style: const TextStyle(
                                          color: textGrey,
                                          fontSize: 11,
                                        ),
                                      ),
                                      if (completedAt != null)
                                        Text(
                                          'Completed: $completedAt',
                                          style: const TextStyle(
                                            color: completedColor,
                                            fontSize: 11,
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // EMPLOYEE PERFORMANCE CARD
  Widget _employeeCard(Map<String, dynamic> employee) {
    final name = employee['name'] as String;

    final total = employee['total'] as int;
    final pending = employee['pending'] as int;
    final inProgress = employee['inProgress'] as int;
    final completed = employee['completed'] as int;

    final percentage = total == 0 ? 0.0 : completed / total;

    final maximum = math.max(
      pending,
      math.max(inProgress, completed),
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showEmployeeTasks(employee),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: const Color(0xFFEAF0FF),
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : '?',
                      style: const TextStyle(
                        color: blue,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: navy,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.open_in_new,
                    size: 16,
                    color: textGrey,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _verticalBar(
                    label: 'Pending',
                    count: pending,
                    maximum: maximum,
                    color: pendingColor,
                  ),
                  _verticalBar(
                    label: 'Progress',
                    count: inProgress,
                    maximum: maximum,
                    color: progressColor,
                  ),
                  _verticalBar(
                    label: 'Completed',
                    count: completed,
                    maximum: maximum,
                    color: completedColor,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Divider(color: borderColor),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total assigned',
                    style: TextStyle(
                      color: textGrey,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    '$total tasks',
                    style: const TextStyle(
                      color: navy,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Completion rate',
                    style: TextStyle(
                      color: textGrey,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    '${(percentage * 100).toStringAsFixed(0)}%',
                    style: const TextStyle(
                      color: completedColor,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: percentage,
                  minHeight: 7,
                  backgroundColor: const Color(0xFFE5E7EB),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    completedColor,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Center(
                child: Text(
                  'Click to view assigned tasks',
                  style: TextStyle(
                    color: blue,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // EMPLOYEE PERFORMANCE SECTION
  Widget _employeePerformanceSection(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> tasks,
  ) {
    final groups = _groupEmployeeTasks(tasks);

    final employees = groups.values.toList()
      ..sort(
        (a, b) => (a['name'] as String).toLowerCase().compareTo(
              (b['name'] as String).toLowerCase(),
            ),
      );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeading(
            'Employee-wise Performance',
            'Compare task status and completion for each employee',
            Icons.groups_rounded,
          ),
          const SizedBox(height: 22),
          if (employees.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'No employee task records found for this period.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: textGrey,
                    fontSize: 13,
                  ),
                ),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 1000
                    ? 3
                    : constraints.maxWidth >= 600
                        ? 2
                        : 1;

                const spacing = 14.0;

                final cardWidth = (constraints.maxWidth - (columns - 1) * spacing) / columns;

                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: employees.map((employee) {
                    return SizedBox(
                      width: cardWidth,
                      child: _employeeCard(employee),
                    );
                  }).toList(),
                );
              },
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Center(
        child: Text('Please log in to view reports.'),
      );
    }

    if (!isAdmin) {
      return const Center(
        child: Text('Reports are available to Admin only.'),
      );
    }

    return Container(
      color: background,
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('tasks').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Unable to load reports: ${snapshot.error}',
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          // APPLY DATE FILTER
          final tasks = snapshot.data?.docs
                  .where(
                    (doc) => _isWithinRange(doc.data()),
                  )
                  .toList() ??
              [];

          // NEWEST TASKS FIRST
          tasks.sort((a, b) {
            final dateA = a.data()['createdAt'];
            final dateB = b.data()['createdAt'];

            final timeA = dateA is Timestamp ? dateA.millisecondsSinceEpoch : 0;

            final timeB = dateB is Timestamp ? dateB.millisecondsSinceEpoch : 0;

            return timeB.compareTo(timeA);
          });

          return SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // DATE FILTER
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Report Period',
                            style: TextStyle(
                              color: navy,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _dateLabel(),
                            style: const TextStyle(
                              color: textGrey,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _selectDateRange,
                      icon: const Icon(
                        Icons.calendar_month,
                        size: 17,
                      ),
                      label: const Text('Date filter'),
                    ),
                    if (_selectedRange != null)
                      IconButton(
                        tooltip: 'Clear date filter',
                        onPressed: () {
                          setState(() {
                            _selectedRange = null;
                          });
                        },
                        icon: const Icon(
                          Icons.close,
                          color: textGrey,
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 22),

                // ONLY EMPLOYEE-WISE PERFORMANCE
                _employeePerformanceSection(tasks),
              ],
            ),
          );
        },
      ),
    );
  }
}
