import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_radius.dart';

/// Colored status chip aligned with order/subscription status colors.
class AppStatusBadge extends StatelessWidget {
  const AppStatusBadge({
    super.key,
    required this.label,
    this.color,
    this.bgColor,
    this.fontSize = 10,
  });

  final String label;
  final Color? color;
  final Color? bgColor;
  final double fontSize;

  /// Resolves foreground + background from a status string.
  factory AppStatusBadge.fromStatus(String status, {double fontSize = 10}) {
    final s = status.toUpperCase();
    Color fg;
    Color bg;
    switch (s) {
      case 'PENDING':
        fg = AppColors.warning; bg = AppColors.warningLight; break;
      case 'ACCEPTED':
        fg = AppColors.primaryMid; bg = AppColors.primaryLight; break;
      case 'PROCESSING':
        fg = const Color(0xFF7C3AED); bg = const Color(0xFFF3E8FF); break;
      case 'OUT FOR DELIVERY':
      case 'DELIVERING':
        fg = const Color(0xFFEA580C); bg = const Color(0xFFFFF7ED); break;
      case 'DELIVERED':
      case 'COMPLETED':
        fg = AppColors.success; bg = AppColors.successLight; break;
      case 'CANCELLED':
      case 'REJECTED':
        fg = AppColors.error; bg = AppColors.errorLight; break;
      case 'ACTIVE':
        fg = AppColors.success; bg = AppColors.successLight; break;
      case 'PAUSED':
        fg = AppColors.warning; bg = AppColors.warningLight; break;
      case 'PAID':
        fg = AppColors.success; bg = AppColors.successLight; break;
      case 'DUE':
        fg = AppColors.warning; bg = AppColors.warningLight; break;
      default:
        fg = AppColors.slate500; bg = AppColors.slate100;
    }
    return AppStatusBadge(label: status, color: fg, bgColor: bg, fontSize: fontSize);
  }

  @override
  Widget build(BuildContext context) {
    final fg = color ?? AppColors.slate500;
    final bg = bgColor ?? AppColors.slate100;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.smBr,
        border: Border.all(color: fg.withValues(alpha: 0.25)),
      ),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          color: fg,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}
