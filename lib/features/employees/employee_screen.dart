import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

class EmployeeScreen extends StatefulWidget {
  const EmployeeScreen({super.key});

  @override
  State<EmployeeScreen> createState() => _EmployeeScreenState();
}

class _EmployeeScreenState extends State<EmployeeScreen> {
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  String _statusFilter = 'All';

  final Color navy = const Color(0xFF142B4A);
  final Color blue = const Color(0xFF2563EB);
  final Color background = const Color(0xFFF5F7FB);

  CollectionReference<Map<String, dynamic>> get _users => FirebaseFirestore.instance.collection('users');

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Creates a temporary password for the new Firebase account.
  String _generateTemporaryPassword() {
    const chars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!@#\$%';
    final random = Random.secure();

    return List.generate(
      24,
      (_) => chars[random.nextInt(chars.length)],
    ).join();
  }

  Future<void> _requireAdmin() async {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      throw Exception('Please sign in first.');
    }

    final adminDoc = await _users.doc(currentUser.uid).get();

    if (!adminDoc.exists) {
      throw Exception('User profile not found.');
    }

    final data = adminDoc.data()!;
    final role = data['role']?.toString().toLowerCase();
    final isActive = data['isActive'] == true;
    final registrationComplete = data['registrationComplete'] == true;

    if (role != 'admin' || !isActive || !registrationComplete) {
      throw Exception('Only an active, registered Admin can manage employees.');
    }
  }

  // Creates an employee using a secondary Firebase Auth instance.
  // This prevents signing out the currently logged-in administrator.

  Future<void> _addEmployee({
    required String name,
    required String email,
    required String phone,
    required String department,
    required String designation,
  }) async {
    await _requireAdmin();

    FirebaseApp? secondaryApp;
    FirebaseAuth? secondaryAuth;

    try {
      final appName = 'employeeCreation_${DateTime.now().microsecondsSinceEpoch}';

      secondaryApp = await Firebase.initializeApp(
        name: appName,
        options: Firebase.app().options,
      );

      secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);

      final credential = await secondaryAuth.createUserWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: _generateTemporaryPassword(),
      );

      final newUser = credential.user;

      if (newUser == null) {
        throw Exception('Firebase did not return the new employee account.');
      }

      await newUser.updateDisplayName(name.trim());

      debugPrint('Employee Auth account created: ${newUser.uid}');

      // Save employee profile in the primary Firestore database.
      await _users.doc(newUser.uid).set({
        'uid': newUser.uid,
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
        'phone': phone.trim(),
        'department': department.trim(),
        'designation': designation.trim(),
        'role': 'employee',
        'isActive': true,
        'registrationComplete': true,
        'createdBy': FirebaseAuth.instance.currentUser!.uid,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      debugPrint('Employee Firestore profile saved: ${newUser.uid}');

      // Verify that the profile was actually saved.
      final employeeDoc = await _users.doc(newUser.uid).get();

      if (!employeeDoc.exists || employeeDoc.data()?['role'] != 'employee') {
        throw Exception('Employee profile was not saved correctly.');
      }

      // Password email is a separate operation.
      try {
        await secondaryAuth.sendPasswordResetEmail(
          email: email.trim().toLowerCase(),
        );
        debugPrint('Password setup email sent.');
      } on FirebaseAuthException catch (e) {
        debugPrint('Password email error: ${e.code} - ${e.message}');
        throw Exception(
          'Employee was created, but password setup email failed: ${e.message}',
        );
      }

      debugPrint('Employee creation completed successfully.');
    } on FirebaseAuthException catch (e) {
      debugPrint('AUTH ERROR: ${e.code} - ${e.message}');
      throw Exception('${e.code}: ${e.message}');
    } on FirebaseException catch (e) {
      debugPrint('FIRESTORE ERROR: ${e.code} - ${e.message}');
      throw Exception('${e.code}: ${e.message}');
    } finally {
      if (secondaryAuth != null) {
        await secondaryAuth.signOut();
      }

      if (secondaryApp != null) {
        await secondaryApp.delete();
      }
    }
  }

  Future<void> _editEmployee(
    String uid, {
    required String name,
    required String phone,
    required String department,
    required String designation,
  }) async {
    await _requireAdmin();

    await _users.doc(uid).update({
      'name': name.trim(),
      'phone': phone.trim(),
      'department': department.trim(),
      'designation': designation.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _toggleEmployeeStatus(
    String uid,
    bool currentStatus,
  ) async {
    await _requireAdmin();

    await _users.doc(uid).update({
      'isActive': !currentStatus,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _showAddEmployeeDialog() async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final phoneController = TextEditingController();
    final departmentController = TextEditingController();
    final designationController = TextEditingController();

    bool saving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Add New Employee'),
              content: SizedBox(
                width: 430,
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _formField(nameController, 'Full Name'),
                        _formField(
                          emailController,
                          'Email Address',
                          keyboardType: TextInputType.emailAddress,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Email is required';
                            }
                            if (!RegExp(
                              r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                            ).hasMatch(value.trim())) {
                              return 'Enter a valid email';
                            }
                            return null;
                          },
                        ),
                        _formField(
                          phoneController,
                          'Phone Number',
                          keyboardType: TextInputType.phone,
                        ),
                        _formField(departmentController, 'Department'),
                        _formField(designationController, 'Designation'),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: navy,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: saving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;

                          setDialogState(() => saving = true);

                          try {
                            await _addEmployee(
                              name: nameController.text,
                              email: emailController.text,
                              phone: phoneController.text,
                              department: departmentController.text,
                              designation: designationController.text,
                            );

                            if (!mounted) return;
                            Navigator.pop(dialogContext);

                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Employee created. Password setup email sent.',
                                ),
                              ),
                            );
                          } catch (e) {
                            setDialogState(() => saving = false);

                            ScaffoldMessenger.of(this.context).showSnackBar(
                              SnackBar(
                                content: Text('Unable to add employee: $e'),
                              ),
                            );
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Create Employee'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    departmentController.dispose();
    designationController.dispose();
  }

  Future<void> _showEditEmployeeDialog(
    String uid,
    Map<String, dynamic> data,
  ) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: data['name']?.toString() ?? '');
    final phoneController = TextEditingController(text: data['phone']?.toString() ?? '');
    final departmentController = TextEditingController(text: data['department']?.toString() ?? '');
    final designationController = TextEditingController(text: data['designation']?.toString() ?? '');

    bool saving = false;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Edit Employee'),
              content: SizedBox(
                width: 430,
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _formField(nameController, 'Full Name'),
                        _formField(phoneController, 'Phone Number'),
                        _formField(departmentController, 'Department'),
                        _formField(designationController, 'Designation'),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: navy,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: saving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;

                          setDialogState(() => saving = true);

                          try {
                            await _editEmployee(
                              uid,
                              name: nameController.text,
                              phone: phoneController.text,
                              department: departmentController.text,
                              designation: designationController.text,
                            );

                            if (!mounted) return;
                            Navigator.pop(dialogContext);

                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                content: Text('Employee updated successfully.'),
                              ),
                            );
                          } catch (e) {
                            setDialogState(() => saving = false);
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              SnackBar(content: Text('Update failed: $e')),
                            );
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    phoneController.dispose();
    departmentController.dispose();
    designationController.dispose();
  }

  Widget _formField(
    TextEditingController controller,
    String label, {
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        validator: validator ??
            (value) {
              if (value == null || value.trim().isEmpty) {
                return '$label is required';
              }
              return null;
            },
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  void _showEmployeeDetails(
    String uid,
    Map<String, dynamic> data,
  ) {
    final isActive = data['isActive'] != false;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(data['name']?.toString() ?? 'Employee Details'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _detailRow('Email', data['email']),
                _detailRow('Phone', data['phone']),
                _detailRow('Department', data['department']),
                _detailRow('Designation', data['designation']),
                _detailRow('Role', data['role']),
                _detailRow('Status', isActive ? 'Active' : 'Inactive'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Widget _detailRow(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF718096),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value?.toString().isNotEmpty == true ? value.toString() : 'Not provided',
              style: const TextStyle(
                color: Color(0xFF142B4A),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _employeeCard(
    String uid,
    Map<String, dynamic> data,
  ) {
    final name = data['name']?.toString() ?? 'Unnamed Employee';
    final email = data['email']?.toString() ?? '';
    final department = data['department']?.toString() ?? 'No department';
    final designation = data['designation']?.toString() ?? 'No designation';
    final isActive = data['isActive'] != false;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFE8EDF4)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 23,
            backgroundColor: blue.withValues(alpha: 0.10),
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : 'E',
              style: TextStyle(
                color: blue,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    color: navy,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  email,
                  style: const TextStyle(
                    color: Color(0xFF718096),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '$department • $designation',
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 7),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isActive ? Colors.green.withValues(alpha: 0.10) : Colors.red.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isActive ? 'Active' : 'Inactive',
                    style: TextStyle(
                      color: isActive ? Colors.green : Colors.red,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Employee actions',
            onSelected: (action) async {
              if (action == 'details') {
                _showEmployeeDetails(uid, data);
              } else if (action == 'edit') {
                await _showEditEmployeeDialog(uid, data);
              } else if (action == 'status') {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(
                      isActive ? 'Deactivate Employee?' : 'Activate Employee?',
                    ),
                    content: Text(
                      isActive ? 'This will mark $name as inactive in the employee directory.' : 'This will mark $name as active in the employee directory.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancel'),
                      ),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Confirm'),
                      ),
                    ],
                  ),
                );

                if (confirmed == true) {
                  try {
                    await _toggleEmployeeStatus(uid, isActive);
                  } catch (e) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Status update failed: $e')),
                    );
                  }
                }
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'details',
                child: Text('View Details'),
              ),
              const PopupMenuItem(
                value: 'edit',
                child: Text('Edit Employee'),
              ),
              PopupMenuItem(
                value: 'status',
                child: Text(isActive ? 'Deactivate' : 'Activate'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return const Center(
        child: Text('Please log in to manage employees.'),
      );
    }

    return Container(
      color: background,
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _users.where('role', isEqualTo: 'employee').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text('Unable to load employees: ${snapshot.error}'),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final employees = snapshot.data?.docs.where((doc) {
                final data = doc.data();
                final name = data['name']?.toString().toLowerCase() ?? '';
                final email = data['email']?.toString().toLowerCase() ?? '';
                final department = data['department']?.toString().toLowerCase() ?? '';
                final designation = data['designation']?.toString().toLowerCase() ?? '';
                final active = data['isActive'] != false;

                final matchesSearch = name.contains(_searchQuery) || email.contains(_searchQuery) || department.contains(_searchQuery) || designation.contains(_searchQuery);

                final matchesStatus = _statusFilter == 'All' || (_statusFilter == 'Active' && active) || (_statusFilter == 'Inactive' && !active);

                return matchesSearch && matchesStatus;
              }).toList() ??
              [];

          final total = snapshot.data?.docs.where((doc) => doc.id != currentUser.uid).length ?? 0;

          final activeCount = snapshot.data?.docs.where((doc) => doc.id != currentUser.uid && doc.data()['isActive'] != false).length ?? 0;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Employee Management',
                            style: TextStyle(
                              color: navy,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 5),
                          const Text(
                            'Manage your organization workforce.',
                            style: TextStyle(
                              color: Color(0xFF718096),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: _showAddEmployeeDialog,
                      icon: const Icon(Icons.person_add_alt_1, size: 18),
                      label: const Text('Add Employee'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: navy,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 600 ? 2 : 1;
                    final width = (constraints.maxWidth - (columns - 1) * 12) / columns;

                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        SizedBox(
                          width: width,
                          child: _statCard(
                            'Total Employees',
                            total,
                            Icons.groups_outlined,
                            blue,
                          ),
                        ),
                        SizedBox(
                          width: width,
                          child: _statCard(
                            'Active Employees',
                            activeCount,
                            Icons.verified_user_outlined,
                            Colors.green,
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 22),
                TextField(
                  controller: _searchController,
                  onChanged: (value) {
                    setState(() => _searchQuery = value.trim().toLowerCase());
                  },
                  decoration: InputDecoration(
                    hintText: 'Search name, email, department...',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE8EDF4)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE8EDF4)),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _statusFilter,
                  decoration: InputDecoration(
                    labelText: 'Filter by status',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'All', child: Text('All Employees')),
                    DropdownMenuItem(value: 'Active', child: Text('Active')),
                    DropdownMenuItem(
                      value: 'Inactive',
                      child: Text('Inactive'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _statusFilter = value);
                    }
                  },
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Employee Directory',
                      style: TextStyle(
                        color: navy,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${employees.length} employees',
                      style: const TextStyle(
                        color: Color(0xFF718096),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (employees.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.people_outline,
                          size: 42,
                          color: Color(0xFF94A3B8),
                        ),
                        SizedBox(height: 10),
                        Text(
                          'No employees found',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF475569),
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Add an employee or change your search filter.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF718096),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...employees.map(
                    (doc) => _employeeCard(doc.id, doc.data()),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _statCard(
    String title,
    int count,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFE8EDF4)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.10),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$count',
                  style: TextStyle(
                    color: navy,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF718096),
                    fontSize: 12,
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
