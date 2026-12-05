import 'package:flutter/material.dart';

/// Small pill chip used across tabs (target / risk / category labels).
class AppChip extends StatelessWidget {
  const AppChip(this.label, {super.key, this.warning = false});

  final String label;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: warning
            ? const Color(0xFFEF5350).withValues(alpha: 0.15)
            : const Color(0xFF2DD4BF).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          color: warning ? const Color(0xFFEF5350) : const Color(0xFF2DD4BF),
        ),
      ),
    );
  }
}
