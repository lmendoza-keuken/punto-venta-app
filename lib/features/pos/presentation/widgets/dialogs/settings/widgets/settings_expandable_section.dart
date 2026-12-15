import 'package:flutter/material.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';

/// Sección colapsable reutilizable para diálogos de configuración.
class SettingsExpandableSection extends StatelessWidget {
  const SettingsExpandableSection({
    super.key,
    required this.icon,
    required this.title,
    required this.children,
    this.subtitle,
    this.initiallyExpanded = false,
    this.maintainState = true,
    this.enabled = true,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final bool initiallyExpanded;
  final bool maintainState;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final muted = Colors.grey.shade600;
    return ExpansionTile(
      maintainState: maintainState,
      initiallyExpanded: initiallyExpanded,
      tilePadding: const EdgeInsets.symmetric(horizontal: 12),
      childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      leading: Icon(icon, color: enabled ? AppColors.primary : muted, size: 22),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: enabled ? null : muted,
        ),
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
      children: children,
    );
  }
}
