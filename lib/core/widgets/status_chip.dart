// ignore: deprecated_member_use
import 'package:flutter/material.dart';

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

    switch (normalized) {
      case 'confirmed':
      case 'active':
      case 'approved':
      case 'paid':
      case 'in_stock':
      case 'instock':
        bgColor = Colors.green.withValues(alpha: 0.15);
        fgColor = Colors.green.shade800;
        break;
      case 'draft':
      case 'pending':
      case 'low':
        bgColor = Colors.amber.withValues(alpha: 0.2);
        fgColor = Colors.amber.shade900;
        break;
      case 'cancelled':
      case 'rejected':
      case 'inactive':
      case 'out_of_stock':
      case 'outofstock':
        bgColor = Colors.red.withValues(alpha: 0.15);
        fgColor = Colors.red.shade800;
        break;
      case 'low_stock':
      case 'low stock':
        bgColor = Colors.deepOrange.withValues(alpha: 0.15);
        fgColor = Colors.deepOrange.shade800;
        break;
      case 'stock_in':
        bgColor = Colors.blue.withValues(alpha: 0.15);
        fgColor = Colors.blue.shade800;
        break;
      default:
        bgColor = Colors.grey.withValues(alpha: 0.15);
        fgColor = Colors.grey.shade800;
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

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fgColor),
            const SizedBox(width: 4),
          ],
          Text(
            displayText,
            style: TextStyle(
              color: fgColor,
              fontWeight: FontWeight.bold,
              fontSize: 11,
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
