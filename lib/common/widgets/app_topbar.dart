import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/constants/app_constants.dart';

class AppTopbar extends StatelessWidget {
  final String title;
  final VoidCallback? onMenuPressed;
  final VoidCallback? onNotificationsPressed;

  const AppTopbar({super.key, required this.title, this.onMenuPressed, this.onNotificationsPressed});

  String _getInitial(String name) {
    return name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'U';
  }

  Future<void> _editProfile(BuildContext context, String currentName, String currentPhone) async {
    final nameController = TextEditingController(text: currentName);
    final phoneController = TextEditingController(text: currentPhone);
    final formKey = GlobalKey<FormState>();

    bool isSaving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text('Edit Profile'),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 38,
                        backgroundColor: AppConstants.primaryColor,
                        child: Text(
                          _getInitial(nameController.text),
                          style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(height: 22),
                      TextFormField(
                        controller: nameController,
                        decoration: const InputDecoration(labelText: 'Full Name', prefixIcon: Icon(Icons.person_outline), border: OutlineInputBorder()),
                        onChanged: (_) => setDialogState(() {}),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter your name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(labelText: 'Phone Number', prefixIcon: Icon(Icons.phone_outlined), border: OutlineInputBorder()),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter your phone number';
                          }

                          if (value.trim().length < 10) {
                            return 'Enter a valid phone number';
                          }

                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      const Text('Your email address cannot be changed here.', style: TextStyle(color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(onPressed: isSaving ? null : () => Navigator.pop(dialogContext), child: const Text('Cancel')),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primaryColor, foregroundColor: Colors.white),
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) {
                            return;
                          }

                          setDialogState(() {
                            isSaving = true;
                          });

                          try {
                            final user = FirebaseAuth.instance.currentUser;

                            if (user == null) {
                              throw Exception('User is not logged in');
                            }

                            final name = nameController.text.trim();
                            final phone = phoneController.text.trim();

                            await FirebaseFirestore.instance.collection('users').doc(user.uid).update({'name': name, 'phone': phone, 'updatedAt': FieldValue.serverTimestamp()});

                            await user.updateDisplayName(name);

                            if (!dialogContext.mounted) return;

                            Navigator.pop(dialogContext);

                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated successfully!'), backgroundColor: Colors.green));
                          } catch (error) {
                            setDialogState(() {
                              isSaving = false;
                            });

                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Profile update failed: $error'), backgroundColor: Colors.red));
                          }
                        },
                  child: isSaving ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    phoneController.dispose();
  }

  void _showProfile(BuildContext context, String name, String email, String phone, String? photoUrl) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('My Profile'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 42,
                  backgroundColor: AppConstants.primaryColor,
                  backgroundImage: photoUrl != null && photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
                  child: photoUrl == null || photoUrl.isEmpty
                      ? Text(
                          _getInitial(name),
                          style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold),
                        )
                      : null,
                ),
                const SizedBox(height: 16),
                Text(name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 18),
                ListTile(leading: const Icon(Icons.email_outlined), title: const Text('Email'), subtitle: Text(email.isEmpty ? 'Not available' : email)),
                ListTile(leading: const Icon(Icons.phone_outlined), title: const Text('Phone'), subtitle: Text(phone.isEmpty ? 'Not available' : phone)),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Close')),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primaryColor, foregroundColor: Colors.white),
              onPressed: () {
                Navigator.pop(dialogContext);
                _editProfile(context, name, phone);
              },
              icon: const Icon(Icons.edit),
              label: const Text('Edit Profile'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    const navy = AppConstants.primaryColor;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 600;

        return Container(
          height: 72,
          padding: EdgeInsets.symmetric(horizontal: isCompact ? 8 : 24),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: Color(0xFFD8DEE7))),
          ),
          child: Row(
            children: [
              if (onMenuPressed != null) IconButton(onPressed: onMenuPressed, icon: const Icon(Icons.menu), color: navy, tooltip: 'Menu'),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: navy, letterSpacing: -0.3),
                ),
              ),
              if (user != null) ...[
                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance.collection('users').doc(user.uid).collection('notifications').where('isRead', isEqualTo: false).snapshots(),
                  builder: (context, snapshot) {
                    final count = snapshot.data?.docs.length ?? 0;

                    return IconButton(
                      tooltip: 'Notifications',
                      onPressed: onNotificationsPressed,
                      icon: Badge(
                        isLabelVisible: count > 0,
                        label: Text(count > 99 ? '99+' : '$count'),
                        child: const Icon(Icons.notifications_outlined, color: navy, size: 25),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 8),
                StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots(),
                  builder: (context, snapshot) {
                    final profile = snapshot.data?.data();
                    final storedName = profile?['name']?.toString() ?? '';
                    final name = storedName.trim().isNotEmpty ? storedName : user.displayName ?? 'User';
                    final email = profile?['email']?.toString() ?? user.email ?? '';
                    final phone = profile?['phone']?.toString() ?? user.phoneNumber ?? '';
                    final photoUrl = profile?['photoUrl']?.toString();
                    final hasPhoto = photoUrl != null && photoUrl.isNotEmpty;

                    final avatar = CircleAvatar(
                      radius: 18,
                      backgroundColor: navy,
                      backgroundImage: hasPhoto ? NetworkImage(photoUrl) : null,
                      child: hasPhoto
                          ? null
                          : Text(
                              _getInitial(name),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                    );

                    return PopupMenuButton<String>(
                      tooltip: 'User Profile',
                      padding: EdgeInsets.zero,
                      position: PopupMenuPosition.under,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      onSelected: (value) {
                        if (value == 'profile') {
                          _showProfile(context, name, email, phone, photoUrl);
                        }
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem<String>(
                          value: 'profile',
                          child: Row(
                            children: [
                              avatar,
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      name,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.w700),
                                    ),
                                    Text(
                                      email,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12, color: Colors.black54),
                                    ),
                                    const Text('View or edit profile', style: TextStyle(fontSize: 12, color: navy)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          avatar,
                          if (!isCompact) ...[
                            const SizedBox(width: 10),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 140),
                              child: Text(
                                name,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: navy, fontWeight: FontWeight.w600),
                              ),
                            ),
                            const Icon(Icons.keyboard_arrow_down, color: navy),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ] else
                const CircleAvatar(radius: 18, child: Icon(Icons.person)),
            ],
          ),
        );
      },
    );
  }
}
