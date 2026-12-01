// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.status,
    this.label,
    this.icon,
  });

  final String status;
  final String? label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final normalized = status.trim().toLowerCase();
    Color bgColor;
    Color fgColor;
    IconData? defaultIcon;

    switch (normalized) {
      case 'confirmed':
      case 'active':
      case 'approved':
      case 'paid':
      case 'in_stock':
      case 'instock':
        bgColor = AppTheme.successContainer;
        fgColor = AppTheme.successColor;
        defaultIcon = Icons.check_circle_rounded;
        break;
      case 'draft':
      case 'pending':
        bgColor = AppTheme.warningContainer;
        fgColor = AppTheme.warningColor;
        defaultIcon = Icons.schedule_rounded;
        break;
      case 'low':
      case 'low_stock':
      case 'low stock':
        bgColor = const Color(0xFFFFF7ED); // Orange 50
        fgColor = const Color(0xFFEA580C); // Orange 600
        defaultIcon = Icons.warning_amber_rounded;
        break;
      case 'cancelled':
      case 'rejected':
      case 'inactive':
      case 'out_of_stock':
      case 'outofstock':
        bgColor = AppTheme.errorContainer;
        fgColor = AppTheme.errorColor;
        defaultIcon = Icons.cancel_rounded;
        break;
      case 'stock_in':
        bgColor = AppTheme.infoContainer;
        fgColor = AppTheme.infoColor;
        defaultIcon = Icons.arrow_downward_rounded;
        break;
      default:
        bgColor = const Color(0xFFF1F5F9);
        fgColor = const Color(0xFF475569);
        defaultIcon = Icons.info_outline_rounded;
        break;
    }

    String defaultLabel;
    switch (normalized) {
      case 'in_stock':
      case 'instock':
        defaultLabel = 'In stock';
        break;
      case 'low':
        defaultLabel = 'Low stock';
        break;
      case 'out_of_stock':
      case 'outofstock':
        defaultLabel = 'Out of stock';
        break;
      default:
        defaultLabel = _formatStatusText(status);
        break;
    }

    final displayText = label ?? defaultLabel;
    final displayIcon = icon ?? defaultIcon;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: fgColor.withValues(alpha: 0.2), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(displayIcon, size: 12, color: fgColor),
          const SizedBox(width: 4),
          Text(
            displayText,
            style: TextStyle(
              color: fgColor,
              fontWeight: FontWeight.w600,
              fontSize: 11,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }

  String _formatStatusText(String text) {
    if (text.isEmpty) return '';
    final words = text.replaceAll('_', ' ').split(' ');
    return words
        .map((w) => w.isNotEmpty ? w[0].toUpperCase() + w.substring(1).toLowerCase() : '')
        .join(' ');
  }
}
