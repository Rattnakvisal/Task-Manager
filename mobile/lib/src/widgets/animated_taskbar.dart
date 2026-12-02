import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app.dart';
import 'motion.dart';

class TaskbarItem {
  const TaskbarItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.badge,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final String? badge;
}

class AnimatedTaskbar extends StatelessWidget {
  const AnimatedTaskbar({
    super.key,
    required this.selectedIndex,
    required this.onItemSelected,
    required this.items,
  });

  final int selectedIndex;
  final ValueChanged<int> onItemSelected;
  final List<TaskbarItem> items;

  @override
  Widget build(BuildContext context) {
    final disableMotion =
        MediaQuery.disableAnimationsOf(context) || isRunningInTest;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.88),
        border: const Border(
          top: BorderSide(
            color: Color(0x1F000000), // iOS 0.5px hairline top border
            width: 0.5,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 16,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
          child: SafeArea(
            top: false,
            child: NavigationBarTheme(
              data: NavigationBarThemeData(
                height: 70,
                backgroundColor: Colors.transparent,
                indicatorColor: const Color(0xFFEDE9FE),
                indicatorShape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                labelTextStyle: WidgetStateProperty.resolveWith((states) {
                  final isSelected = states.contains(WidgetState.selected);
                  return TextStyle(
                    fontSize: 11,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? brandPurple : const Color(0xFF8E8E93),
                    letterSpacing: -0.2,
                  );
                }),
                iconTheme: WidgetStateProperty.resolveWith((states) {
                  final isSelected = states.contains(WidgetState.selected);
                  return IconThemeData(
                    size: 23,
                    color: isSelected ? brandPurple : const Color(0xFF8E8E93),
                  );
                }),
              ),
              child: NavigationBar(
                selectedIndex: selectedIndex,
                onDestinationSelected: (index) {
                  if (index != selectedIndex) {
                    HapticFeedback.selectionClick();
                    onItemSelected(index);
                  }
                },
                animationDuration: motionDuration(context, 300),
                destinations: [
                  for (var i = 0; i < items.length; i++)
                    NavigationDestination(
                      icon: _buildIcon(
                        items[i].icon,
                        items[i].badge,
                        isSelected: false,
                        disableMotion: disableMotion,
                      ),
                      selectedIcon: _buildIcon(
                        items[i].selectedIcon,
                        items[i].badge,
                        isSelected: true,
                        disableMotion: disableMotion,
                      ),
                      label: items[i].label,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIcon(
    IconData iconData,
    String? badge, {
    required bool isSelected,
    required bool disableMotion,
  }) {
    final iconWidget = disableMotion || !isSelected
        ? Icon(iconData)
        : TweenAnimationBuilder<double>(
            key: ValueKey('tab-bounce-$selectedIndex'),
            tween: Tween<double>(begin: 0.84, end: 1.0),
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutBack,
            builder: (context, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: Icon(iconData),
          );

    if (badge == null) return iconWidget;
    return Badge(
      label: Text(badge),
      backgroundColor: const Color(0xFFFF3B30), // Apple iOS System Red
      child: iconWidget,
    );
  }
}
