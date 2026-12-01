import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Full-screen loading scaffold.
class AppLoadingState extends StatelessWidget {
  const AppLoadingState({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: Center(
        child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2.5),
      ),
    );
  }
}

/// Inline centered loading indicator (no scaffold).
class AppLoadingIndicator extends StatelessWidget {
  const AppLoadingIndicator({super.key, this.color = AppColors.primary});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: CircularProgressIndicator(color: color, strokeWidth: 2.5),
    );
  }
}
