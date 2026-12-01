import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:greenwashco_vendor/src/features/auth/presentation/controllers/auth_controller.dart';
import 'package:greenwashco_vendor/src/features/auth/domain/entities/user.dart';
import 'package:greenwashco_vendor/src/features/dashboard/presentation/views/main_view.dart';
import 'package:greenwashco_vendor/core/constants/app_colors.dart';
import 'package:greenwashco_vendor/src/features/profile/presentation/views/store_settings_view.dart';
import 'package:greenwashco_vendor/src/features/sales/presentation/views/sales_view.dart';
import 'package:greenwashco_vendor/src/features/riders/presentation/views/rider_view.dart';
import 'package:greenwashco_vendor/src/features/reviews/presentation/views/reviews_view.dart';
import 'package:greenwashco_vendor/src/features/services/presentation/views/services_view.dart';
import 'package:greenwashco_vendor/src/features/services/presentation/views/garment_pricing_view.dart';
import 'package:greenwashco_vendor/core/utils/safe_nav.dart';

class ProfileView extends ConsumerWidget {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);
    final user = authState.user;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      // appBar: AppBar(
      //   backgroundColor: AppColors.scaffoldBg,
      //   elevation: 0,
      //   centerTitle: true,
      //   // leading: IconButton(
      //   //   icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: AppColors.slate800),
      //   //   onPressed: () => ref.read(mainNavIndexProvider.notifier).goBack(),
      //   // ),
      //   title: const Text(
      //     '',
      //     style: TextStyle(
      //       fontWeight: FontWeight.w600,
      //       fontSize: 18,
      //       color: AppColors.slate800,
      //     ),
      //   ),
      // ),
      body: SafeArea(
        child: Column(
          children: [
            // Uniform back button header row
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () =>
                        ref.read(mainNavIndexProvider.notifier).setIndex(0),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.slate100,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 18,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Store & Profile',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 22,
                            color: AppColors.textPrimary,
                            letterSpacing: -0.5,
                          ),
                        ),
                        Text(
                          'Settings & management',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            _buildUniqueWhiteProfileHeader(context, ref, user),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async =>
                    ref.read(authControllerProvider.notifier).refreshProfile(),
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'BUSINESS COMMAND CENTER',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildUniqueActionCard(
                          context,
                          ref,
                          onTap: () => SafeNav.push(
                            context,
                            MaterialPageRoute(
                              settings: const RouteSettings(name: 'SalesView'),
                              builder: (_) => const SalesView(),
                            ),
                          ),
                          icon: Icons.analytics_rounded,
                          title: 'Revenue & Payouts',
                          subtitle: 'Track your earnings and settlements',
                          color: AppColors.primaryMid,
                        ),
                        _buildUniqueActionCard(
                          context,
                          ref,
                          onTap: () => SafeNav.push(
                            context,
                            MaterialPageRoute(
                              settings: const RouteSettings(name: 'RiderView'),
                              builder: (_) => const RiderView(),
                            ),
                          ),
                          icon: Icons.directions_bike_rounded,
                          title: 'Rider Management',
                          subtitle: 'Manage your delivery fleet',
                          color: const Color(0xFF10B981),
                        ),
                        _buildUniqueActionCard(
                          context,
                          ref,
                          onTap: () => SafeNav.push(
                            context,
                            MaterialPageRoute(
                              settings: const RouteSettings(
                                name: 'ReviewsView',
                              ),
                              builder: (_) => const ReviewsView(),
                            ),
                          ),
                          icon: Icons.rate_review_rounded,
                          title: 'Customer Reviews',
                          subtitle: 'View feedback and ratings',
                          color: const Color(0xFFF59E0B),
                        ),
                        _buildUniqueActionCard(
                          context,
                          ref,
                          onTap: () => ref
                              .read(mainNavIndexProvider.notifier)
                              .setIndex(3),
                          icon: Icons.people_alt_rounded,
                          title: 'Customer Directory',
                          subtitle: 'Manage your customer base',
                          color: const Color(0xFF8B5CF6),
                        ),
                        _buildUniqueActionCard(
                          context,
                          ref,
                          onTap: () => SafeNav.push(
                            context,
                            MaterialPageRoute(
                              settings: const RouteSettings(
                                name: 'ServicesView',
                              ),
                              builder: (_) => const ServicesView(),
                            ),
                          ),
                          icon: Icons.local_laundry_service_rounded,
                          title: 'My Services',
                          subtitle: 'Add services & set pricing',
                          color: AppColors.primary,
                        ),
                        _buildUniqueActionCard(
                          context,
                          ref,
                          onTap: () => SafeNav.push(
                            context,
                            MaterialPageRoute(
                              settings: const RouteSettings(
                                name: 'GarmentPricingView',
                              ),
                              builder: (_) => const GarmentPricingView(),
                            ),
                          ),
                          icon: Icons.checkroom_rounded,
                          title: 'Garment Pricing',
                          subtitle: 'Set what customers pay per garment',
                          color: const Color(0xFFEC4899),
                        ),
                        _buildUniqueActionCard(
                          context,
                          ref,
                          onTap: () => SafeNav.push(
                            context,
                            MaterialPageRoute(
                              settings: const RouteSettings(
                                name: 'StoreSettingsView',
                              ),
                              builder: (_) => const StoreSettingsView(),
                            ),
                          ),
                          icon: Icons.store_rounded,
                          title: 'Store Settings',
                          subtitle: 'Update profile and location',
                          color: const Color(0xFF64748B),
                        ),

                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: OutlinedButton(
                            onPressed: () => _confirmLogout(context, ref),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              side: const BorderSide(
                                color: Color(0xFFE2E8F0),
                                width: 1.5,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: const Text(
                              'LOGOUT STORE SESSION',
                              style: TextStyle(
                                color: Color(0xFFEF4444),
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Center(
                          child: Column(
                            children: [
                              Image.asset(
                                'assets/images/app_logo.png',
                                height: 60,
                                opacity: const AlwaysStoppedAnimation(0.2),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'GreenWashCo VENDOR v1.0.0',
                                style: TextStyle(
                                  color: Color(0xFF94A3B8),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUniqueWhiteProfileHeader(
    BuildContext context,
    WidgetRef ref,
    User? user,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Stack(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.primary,
                child: Text(
                  (user?.name.isNotEmpty == true ? user!.name[0] : 'D')
                      .toUpperCase(),
                  style: const TextStyle(
                    fontSize: 22,
                    color: Colors.white,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (user?.name ?? 'Akshay Srivastava'),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w500,
                        color: AppColors.slate800,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      (user?.email ?? 'aaayushsri2612@gmail.com'),
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.slate500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(
                            Icons.check_circle,
                            color: Color(0xFF16A34A),
                            size: 14,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'VERIFIED PARTNER',
                            style: TextStyle(
                              color: Color(0xFF16A34A),
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 24), // space for edit icon
            ],
          ),
          Positioned(
            right: 0,
            top: 0,
            child: InkWell(
              onTap: () => SafeNav.push(
                context,
                MaterialPageRoute(
                  settings: const RouteSettings(name: 'StoreSettingsView'),
                  builder: (_) => const StoreSettingsView(),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(4.0),
                child: Icon(Icons.edit, color: AppColors.primary, size: 20),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Widget _buildDarkDetailRow(IconData icon, String text) {
  //   return Row(
  //     children: [
  //       Icon(icon, size: 12, color: const Color(0xFF64748B)),
  //       const SizedBox(width: 8),
  //       Expanded(
  //         child: Text(
  //           text,
  //           style: const TextStyle(
  //             color: Color(0xFF475569),
  //             fontSize: 12,
  //             fontWeight: FontWeight.w500,
  //           ),
  //           maxLines: 1,
  //           overflow: TextOverflow.ellipsis,
  //         ),
  //       ),
  //     ],
  //   );
  // }

  Widget _buildUniqueActionCard(
    BuildContext context,
    WidgetRef ref, {
    required VoidCallback onTap,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: const Color(0xFFF1F5F9), // light grey border
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Container(
                height: 40,
                width: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: AppColors.slate800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.slate500,
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.slate500,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmLogout(BuildContext context, WidgetRef ref) {
    SafeNav.showDlg(
      context,
      (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Logout Session?',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        content: const Text(
          'Are you sure you want to end your store session?',
          style: TextStyle(color: Colors.grey),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'CANCEL',
              style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
            ),
          ),
          TextButton(
            onPressed: () {
              ref.read(authControllerProvider.notifier).logout();
              Navigator.pop(ctx);
            },
            child: const Text(
              'LOGOUT',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      key: 'ConfirmLogoutDialog',
    );
  }
}
