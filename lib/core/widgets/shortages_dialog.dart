// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'dialog_title_row.dart';

class ShortagesDialog extends StatelessWidget {
  const ShortagesDialog({
    super.key,
    required this.message,
    required this.shortages,
    this.note,
    this.title = 'Insufficient Stock / Shortages',
    this.icon = Icons.inventory_2_outlined,
    this.iconColor = Colors.orange,
  });

  final String message;
  final List<Map<String, dynamic>> shortages;
  final String? note;
  final String title;
  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: DialogTitleRow(
        icon: icon,
        iconColor: iconColor,
        title: title,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message),
            if (note != null && note!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(note!, style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
            const SizedBox(height: 12),
            ...shortages.map((s) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  '• ${s['product_name'] ?? 'Product #${s['product_id']}'}: Requested ${s['requested']}, Available ${s['available']}',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
              );
            }),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('OK'),
        ),
      ],
    );
  }
}
