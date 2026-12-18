import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';

class AppSidebar extends StatelessWidget {
  final String selectedMenu;
  final Function(String) onMenuSelected;
  final bool isAdmin;
  const AppSidebar({
    super.key,
    required this.selectedMenu,
    required this.onMenuSelected,
    required this.isAdmin,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 250,
      color: AppConstants.primaryColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Branding
          Container(
            height: 90,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                Container(
                  height: 42,
                  width: 42,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.factory_outlined,
                    color: AppConstants.primaryColor,
                    size: 27,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'MANUFACTURING',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.7,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'BUSINESS MANAGEMENT',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 9,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const Divider(color: Colors.white24, height: 1),

          const Padding(
            padding: EdgeInsets.fromLTRB(20, 24, 16, 10),
            child: Text(
              'WORKSPACE',
              style: TextStyle(
                color: Colors.white54,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 1,
              ),
            ),
          ),

          // Dashboard
          _menuItem(
            icon: Icons.dashboard_outlined,
            title: 'Dashboard',
          ),

          // Product Management - Admin and Employee
          _menuItem(
            icon: Icons.inventory_2_outlined,
            title: 'Product Management',
          ),

          // Tasks
          _menuItem(
            icon: Icons.task_alt_outlined,
            title: 'Tasks',
          ),

          // Live Chat
          _menuItem(
            icon: Icons.chat_outlined,
            title: 'Live Chat',
          ),

          // Reports
          if (isAdmin)
            _menuItem(
              icon: Icons.report_outlined,
              title: 'Report',
            ),

          // Employee Management
          if (isAdmin)
            _menuItem(
              icon: Icons.people_alt_outlined,
              title: 'Employee',
            ),

          _menuItem(
            icon: Icons.notifications_outlined,
            title: 'Notifications',
          ),
          const Spacer(),

          const Divider(color: Colors.white24),

          // Logout
          _menuItem(
            icon: Icons.logout_outlined,
            title: 'Logout',
          ),

          const SizedBox(height: 15),
        ],
      ),
    );
  }

  Widget _menuItem({
    required IconData icon,
    required String title,
  }) {
    final bool isSelected = selectedMenu == title;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 3,
      ),
      child: Material(
        color: isSelected ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => onMenuSelected(title),
          child: SizedBox(
            height: 46,
            child: Row(
              children: [
                const SizedBox(width: 14),
                Icon(
                  icon,
                  color: isSelected ? AppConstants.primaryColor : Colors.white,
                  size: 21,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: isSelected ? AppConstants.primaryColor : Colors.white,
                      fontSize: 14,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
