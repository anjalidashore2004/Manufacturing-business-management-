import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';

class AppSidebar extends StatelessWidget {
  final String selectedMenu;
  final Function(String) onMenuSelected;
  final bool isAdmin;
  const AppSidebar({super.key, required this.selectedMenu, required this.onMenuSelected, required this.isAdmin});

  static const Color _amber = Color(0xFFF2B233);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppConstants.primaryColor,
      child: SizedBox(
        width: 250,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 72,
                child: Row(
                  children: [
                    const SizedBox(width: 18),
                    Container(
                      height: 40,
                      width: 40,
                      decoration: BoxDecoration(color: _amber, borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.factory_outlined, color: AppConstants.primaryColor, size: 24),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Manufacturing',
                            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                          Text('Business management', style: TextStyle(color: Colors.white60, fontSize: 11)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(color: Colors.white12, height: 1),
              // Scrolls on short screens instead of overflowing.
              Expanded(
                child: ListView(padding: const EdgeInsets.symmetric(vertical: 12), children: [_menuItem(Icons.dashboard_outlined, 'Dashboard'), _group('Operations'), _menuItem(Icons.inventory_2_outlined, 'Item Management'), _menuItem(Icons.people_alt_outlined, 'Customer Management'), _menuItem(Icons.local_shipping_outlined, 'Supplier Management'), _menuItem(Icons.shopping_cart_outlined, 'Purchase Management'), _group('Team'), _menuItem(Icons.task_alt_outlined, 'Tasks'), _menuItem(Icons.chat_outlined, 'Live Chat'), if (isAdmin) _menuItem(Icons.bar_chart_outlined, 'Report'), if (isAdmin) _menuItem(Icons.badge_outlined, 'Employee'), _menuItem(Icons.notifications_outlined, 'Notifications')]),
              ),
              const Divider(color: Colors.white12, height: 1),
              const SizedBox(height: 8),
              _menuItem(Icons.logout_outlined, 'Logout'),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _group(String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(26, 18, 16, 6),
      child: Text(
        label,
        style: const TextStyle(color: Colors.white54, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _menuItem(IconData icon, String title) {
    final isSelected = selectedMenu == title;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Material(
        color: isSelected ? Colors.white.withValues(alpha: 0.12) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => onMenuSelected(title),
          child: SizedBox(
            height: 44,
            child: Row(
              children: [
                Container(width: 3, height: 22, color: isSelected ? _amber : Colors.transparent),
                const SizedBox(width: 11),
                Icon(icon, color: isSelected ? _amber : Colors.white70, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: isSelected ? Colors.white : Colors.white70, fontSize: 14, fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
