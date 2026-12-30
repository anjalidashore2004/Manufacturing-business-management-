import 'dart:async';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../features/reports/reports_screen.dart';
import '../features/tasks/task_screen.dart';
import '../features/chat/chat_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/notifications/notification_screen.dart';
import '../features/employees/employee_screen.dart';
import '../features/production_inventory/screens/item_management_screen.dart';
import '../features/production_inventory/screens/customer_management_screen.dart';
import '../features/production_inventory/screens/supplier_management_screen.dart';
import '../features/production_inventory/screens/purchase_management_screen.dart';
import '../common/widgets/app_sidebar.dart';
import '../common/widgets/app_topbar.dart';
import '../core/services/notification_service.dart';

class AppShell extends StatefulWidget {
  final String role;

  const AppShell({super.key, required this.role});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  String selectedMenu = 'Dashboard';

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _notificationSubscription;

  bool _firstNotificationSnapshot = true;

  bool get isAdmin => widget.role == 'admin';

  List<String> get navigationMenus {
    if (isAdmin) {
      return ['Dashboard', 'Item Management', 'Customer Management', 'Supplier Management', 'Purchase Management', 'Tasks', 'Live Chat', 'Report', 'Employee', 'Notifications'];
    }

    return ['Dashboard', 'Item Management', 'Customer Management', 'Supplier Management', 'Purchase Management', 'Tasks', 'Live Chat', 'Notifications'];
  }

  @override
  void initState() {
    super.initState();

    _listenForNotifications();

    unawaited(NotificationService.instance.initializeForCurrentUser());
  }

  void _listenForNotifications() {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    _notificationSubscription?.cancel();
    _firstNotificationSnapshot = true;

    _notificationSubscription = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('notifications')
        .where('isRead', isEqualTo: false)
        .snapshots()
        .listen(
          (snapshot) {
            if (_firstNotificationSnapshot) {
              _firstNotificationSnapshot = false;
              return;
            }

            for (final change in snapshot.docChanges) {
              if (change.type != DocumentChangeType.added || !mounted) {
                continue;
              }

              final notification = change.doc.data();

              // ChatScreen handles chat message popups.
              if (notification?['type'] == 'chat_message') {
                continue;
              }

              final title = notification?['title']?.toString() ?? 'Notification';

              final message = notification?['message']?.toString() ?? '';

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      if (message.isNotEmpty) ...[const SizedBox(height: 4), Text(message)],
                    ],
                  ),
                  duration: const Duration(seconds: 5),
                  behavior: SnackBarBehavior.floating,
                  action: SnackBarAction(
                    label: 'VIEW',
                    textColor: Colors.white,
                    onPressed: () {
                      _onMenuSelected('Notifications');
                    },
                  ),
                ),
              );
            }
          },
          onError: (error) {
            debugPrint('Notification listener error: $error');
          },
        );
  }

  @override
  void dispose() {
    _notificationSubscription?.cancel();
    unawaited(NotificationService.instance.dispose());
    super.dispose();
  }

  void _onMenuSelected(String menu) {
    if (menu == 'Logout') {
      _confirmLogout();
      return;
    }

    // Employees cannot open admin-only screens.
    if (!isAdmin && (menu == 'Report' || menu == 'Employee')) {
      return;
    }

    if (!navigationMenus.contains(menu) || !mounted) return;

    setState(() {
      selectedMenu = menu;
    });

    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Logout'),
          content: const Text(
            'Are you sure you want to logout from '
            'Manufacturing Business Management System?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Logout'),
            ),
          ],
        );
      },
    );

    if (shouldLogout != true || !mounted) return;

    try {
      await FirebaseAuth.instance.signOut();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Logout failed: $e'), backgroundColor: Colors.red));
    }
  }

  Widget _buildPage() {
    switch (selectedMenu) {
      case 'Dashboard':
        return DashboardScreen(role: widget.role);

      case 'Item Management':
        return const ItemManagementScreen();

      case 'Customer Management':
        return const CustomerManagementScreen();

      case 'Supplier Management':
        return const SupplierManagementScreen();

      case 'Purchase Management':
        return const PurchaseManagementScreen();

      case 'Tasks':
        return const TaskScreen();

      case 'Live Chat':
        return const ChatScreen();

      case 'Notifications':
        return NotificationScreen(onNavigate: _onMenuSelected);

      case 'Report':
        if (isAdmin) {
          return ReportsScreen(role: widget.role);
        }
        break;

      case 'Employee':
        if (isAdmin) {
          return const EmployeeScreen();
        }
        break;
    }

    return const Center(child: Text('Page not available'));
  }

  int _getBottomIndex() {
    final index = navigationMenus.indexOf(selectedMenu);
    return index == -1 ? 0 : index;
  }

  IconData _menuIcon(String menu) {
    switch (menu) {
      case 'Dashboard':
        return Icons.dashboard_outlined;
      case 'Item Management':
        return Icons.inventory_2_outlined;

      case 'Customer Management':
        return Icons.people_alt;

      case 'Supplier Management':
        return Icons.local_shipping_outlined;

      case 'Purchase Management':
        return Icons.shopping_cart_outlined;

      case 'Tasks':
        return Icons.task_alt_outlined;
      case 'Live Chat':
        return Icons.chat_outlined;
      case 'Report':
        return Icons.report_outlined;
      case 'Employee':
        return Icons.people_alt_outlined;
      case 'Notifications':
        return Icons.notifications_outlined;
      default:
        return Icons.circle_outlined;
    }
  }

  IconData _activeMenuIcon(String menu) {
    switch (menu) {
      case 'Dashboard':
        return Icons.dashboard;
      case 'Item Management':
        return Icons.inventory_2;

      case 'Customer Management':
        return Icons.people_alt;

      case 'Supplier Management':
        return Icons.local_shipping;

      case 'Purchase Management':
        return Icons.shopping_cart_outlined;

      case 'Tasks':
        return Icons.task_alt;
      case 'Live Chat':
        return Icons.chat;
      case 'Report':
        return Icons.report;
      case 'Employee':
        return Icons.people;
      case 'Notifications':
        return Icons.notifications;
      default:
        return Icons.circle;
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isDesktop = constraints.maxWidth >= 700;

        return Scaffold(
          key: _scaffoldKey,
          drawer: isDesktop
              ? null
              : Drawer(
                  width: 250,
                  child: AppSidebar(selectedMenu: selectedMenu, onMenuSelected: _onMenuSelected, isAdmin: isAdmin),
                ),
          body: Row(
            children: [
              if (isDesktop) AppSidebar(selectedMenu: selectedMenu, onMenuSelected: _onMenuSelected, isAdmin: isAdmin),
              Expanded(
                child: Column(
                  children: [
                    AppTopbar(
                      title: selectedMenu,
                      onMenuPressed: isDesktop
                          ? null
                          : () {
                              _scaffoldKey.currentState?.openDrawer();
                            },
                      onNotificationsPressed: () {
                        _onMenuSelected('Notifications');
                      },
                    ),
                    Expanded(child: _buildPage()),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: isDesktop
              ? null
              : BottomNavigationBar(
                  type: BottomNavigationBarType.fixed,
                  currentIndex: _getBottomIndex(),
                  onTap: (index) {
                    _onMenuSelected(navigationMenus[index]);
                  },
                  items: navigationMenus.map((menu) {
                    return BottomNavigationBarItem(icon: Icon(_menuIcon(menu)), activeIcon: Icon(_activeMenuIcon(menu)), label: menu);
                  }).toList(),
                ),
        );
      },
    );
  }
}
