
import 'package:flutter/material.dart';
import 'package:greenwashco_vendor/core/constants/app_colors.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:greenwashco_vendor/src/features/auth/presentation/controllers/auth_controller.dart';
import 'onboarding_view.dart';

class StatusView extends ConsumerStatefulWidget {
  const StatusView({super.key});

  @override
  ConsumerState<StatusView> createState() => _StatusViewState();
}

class _StatusViewState extends ConsumerState<StatusView> {
  String _lastChecked = 'just now';
  bool _refreshing = false;

  void _showContactSupport() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36, height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text('Contact Support',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
            const SizedBox(height: 4),
            const Text('Reach us for any approval queries or help.',
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B))),
            const SizedBox(height: 20),
            _contactOption(
              icon: Icons.call_rounded,
              iconColor: const Color(0xFF16A34A),
              bgColor: const Color(0xFFF0FDF4),
              title: 'Call Us',
              subtitle: '+91 94557 91624',
              onTap: () => launchUrl(Uri.parse('tel:+919455791624')),
            ),
            const SizedBox(height: 12),
            _contactOption(
              icon: Icons.email_rounded,
              iconColor: const Color(0xFF2563EB),
              bgColor: AppColors.primaryLight,
              title: 'Email Us',
              subtitle: 'support@greenwashco.in',
              onTap: () => launchUrl(Uri.parse('mailto:support@greenwashco.in?subject=Vendor Support Query')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _contactOption({
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: iconColor.withValues(alpha: 0.15)),
        ),
        child: Row(
          children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF0F172A))),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: TextStyle(fontSize: 13, color: iconColor, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, size: 14, color: iconColor.withValues(alpha: 0.6)),
          ],
        ),
      ),
    );
  }

  Future<void> _refresh() async {
    setState(() {
      _refreshing = true;
      _lastChecked = 'just now';
    });
    await ref.read(authControllerProvider.notifier).refreshProfile();
    if (mounted) setState(() => _refreshing = false);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final isUnderReview = user?.status == 'under_review';

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _buildHeader(user?.name ?? 'Vendor')),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    const SizedBox(height: 16),
                    isUnderReview
                        ? _buildUnderReviewCard()
                        : _buildRejectedCard(user?.rejectionReason),
                    const SizedBox(height: 16),
                    if (isUnderReview) ...[
                      _buildLaunchChecklist(),
                      const SizedBox(height: 16),
                    ],
                    _buildStats(),
                    const SizedBox(height: 16),
                    _buildSubmittedDetails(user),
                    const SizedBox(height: 16),
                    _buildFaq(),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────────

  Widget _buildHeader(String name) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          Image.asset('assets/images/app_logo.png', height: 32),
          const SizedBox(width: 10),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('GreenWashCo',
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white)),
              Text('Clean Clothes, Greener Planet.',
                  style: TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
            ],
          ),
          const Spacer(),
          TextButton.icon(
            onPressed: () => ref.read(authControllerProvider.notifier).logout(),
            icon: const Icon(Icons.logout_rounded, size: 16, color: Color(0xFF94A3B8)),
            label: const Text('Logout',
                style: TextStyle(color: Color(0xFF94A3B8), fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  // ── Under-review card ─────────────────────────────────────────────────────────

  Widget _buildUnderReviewCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.access_time_rounded,
                    color: Color(0xFF2563EB), size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Application under review',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A))),
                    const SizedBox(height: 4),
                    const Text(
                      'Our team is verifying your details. You\'ll get full dashboard access within 24–48 hours.',
                      style: TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4),
                    ),
                    const SizedBox(height: 12),
                    // ETA Badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF7ED),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFFED7AA)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.schedule_rounded, size: 12, color: Color(0xFFD97706)),
                          SizedBox(width: 4),
                          Text('ETA: within 48 hours',
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFD97706))),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Refresh row
                    _refreshing
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF2563EB)))
                        : GestureDetector(
                            onTap: _refresh,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.refresh_rounded, size: 14, color: Color(0xFF64748B)),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    'Last checked $_lastChecked · Refresh',
                                    style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          // Progress tracker
          _buildProgressTracker(activeIndex: 1),
          const SizedBox(height: 24),
          // Contact support
          OutlinedButton.icon(
            onPressed: _showContactSupport,
            icon: const Icon(Icons.headset_mic_outlined, size: 18),
            label: const Text('Contact Support'),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF374151),
              side: const BorderSide(color: Color(0xFFE5E7EB)),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ),
    );
  }

  // ── Rejected card ─────────────────────────────────────────────────────────────

  Widget _buildRejectedCard(String? reason) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.cancel_outlined, color: Color(0xFFDC2626), size: 24),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Application not approved',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
                    SizedBox(height: 4),
                    Text(
                      'Your application did not meet our criteria. Update your details and resubmit.',
                      style: TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (reason != null && reason.isNotEmpty) ...[
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('REJECTION REASON',
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFDC2626),
                          letterSpacing: 1)),
                  const SizedBox(height: 6),
                  Text(reason,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w500, color: Color(0xFF1F2937))),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          _buildProgressTracker(activeIndex: 1),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const OnboardingView()),
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Update & Resubmit',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _showContactSupport,
                  icon: const Icon(Icons.headset_mic_outlined, size: 18),
                  label: const Text('Contact Support',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF374151),
                    side: const BorderSide(color: Color(0xFFE5E7EB)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Progress tracker ──────────────────────────────────────────────────────────

  Widget _buildProgressTracker({required int activeIndex}) {
    const steps = [
      (Icons.check_circle_rounded, 'Submitted'),
      (Icons.verified_user_outlined, 'Under Review'),
      (Icons.star_outline_rounded, 'Approved'),
      (Icons.rocket_launch_outlined, 'Live'),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final stepWidth = constraints.maxWidth / steps.length;
        final halfStepWidth = stepWidth / 2;

        return Stack(
          clipBehavior: Clip.none,
          children: [
            // Background lines
            Positioned(
              top: 18, // Center vertically with the 36px high icon
              left: halfStepWidth,
              right: halfStepWidth,
              child: Row(
                children: List.generate(steps.length - 1, (i) {
                  final active = i < activeIndex;
                  return Expanded(
                    child: Container(
                      height: 2,
                      color: active ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0),
                    ),
                  );
                }),
              ),
            ),
            // Steps
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: List.generate(steps.length, (i) {
                final active = i <= activeIndex;
                return Expanded(
                  child: Column(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: active ? const Color(0xFF2563EB) : const Color(0xFFF1F5F9),
                          border: Border.all(
                            color: active ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0),
                            width: 2,
                          ),
                        ),
                        child: Icon(
                          steps[i].$1,
                          size: 18,
                          color: active ? Colors.white : const Color(0xFFCBD5E1),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        steps[i].$2,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                          color: active ? const Color(0xFF2563EB) : const Color(0xFF94A3B8),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                );
              }),
            ),
          ],
        );
      },
    );
  }

  // ── Launch checklist ──────────────────────────────────────────────────────────

  Widget _buildLaunchChecklist() {
    const tasks = [
      (Icons.download_rounded, 'Download the GreenWashCo Vendor app', 'Get notified the moment you go live'),
      (Icons.inventory_2_outlined, 'Prepare your product list & prices', 'Have 5–10 SKUs ready to publish on day one'),
      (Icons.account_balance_outlined, 'Keep bank account details handy', 'Needed for payouts; we\'ll ask after approval'),
      (Icons.phone_outlined, 'Save support contact', '+91 98765 43210 — for any approval queries'),
      (Icons.play_circle_outline_rounded, 'Watch the 3-min onboarding video', 'Learn the dashboard before you log in'),
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('WHILE YOU WAIT',
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF38BDF8),
                          letterSpacing: 1.2)),
                  SizedBox(height: 4),
                  Text('Get ready to launch 🚀',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Colors.white)),
                  SizedBox(height: 2),
                  Text('5 quick things to do today, so you can sell on day one.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
                ],
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text('0 of 5 done',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF64748B))),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...tasks.map((t) => _buildChecklistItem(t.$1, t.$2, t.$3)),
        ],
      ),
    );
  }

  Widget _buildChecklistItem(IconData icon, String title, String subtitle) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: const Color(0xFF60A5FA)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Stats ─────────────────────────────────────────────────────────────────────

  Widget _buildStats() {
    const stats = [
      (Icons.group_outlined, '500+', 'ACTIVE VENDORS'),
      (Icons.star_rounded, '4.8★', 'VENDOR RATING'),
      (Icons.timer_outlined, '~36hr', 'AVG APPROVAL'),
      (Icons.verified_outlined, '99%', 'APPROVAL RATE'),
    ];
    return Column(
      children: [
        Row(children: [
          Expanded(child: _statCard(stats[0])),
          const SizedBox(width: 10),
          Expanded(child: _statCard(stats[1])),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: _statCard(stats[2])),
          const SizedBox(width: 10),
          Expanded(child: _statCard(stats[3])),
        ]),
      ],
    );
  }

  Widget _statCard((IconData, String, String) s) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(s.$1, color: const Color(0xFF60A5FA), size: 22),
          const SizedBox(height: 10),
          Text(s.$2,
              style: const TextStyle(
                  fontSize: 26, fontWeight: FontWeight.w900, color: Colors.white)),
          const SizedBox(height: 3),
          Text(s.$3,
              style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF64748B),
                  letterSpacing: 0.6)),
        ],
      ),
    );
  }

  // ── Submitted details ─────────────────────────────────────────────────────────

  Widget _buildSubmittedDetails(dynamic user) {
    final bd = user?.businessDetails as Map<String, dynamic>?;
    final loc = bd?['location'] as Map<String, dynamic>?;
    final legal = bd?['legal'] as Map<String, dynamic>?;

    String address = '';
    if (loc != null) {
      final parts = [
        loc['area'],
        loc['addressLine1'],
        loc['city'],
        loc['state'],
        if (loc['pincode'] != null) '- ${loc['pincode']}',
      ].whereType<String>().where((s) => s.isNotEmpty).toList();
      address = parts.join(', ');
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Submitted Details',
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white)),
          const SizedBox(height: 16),
          _detailRow('STORE NAME', user?.shopName ?? bd?['businessName'] ?? 'N/A'),
          _detailRow('OWNER', user?.name ?? 'N/A'),
          _detailRow('WHATSAPP', bd?['whatsappNumber'] ?? user?.phone ?? 'N/A'),
          if (bd?['yearsInBusiness'] != null)
            _detailRow('YEARS IN BUSINESS', bd!['yearsInBusiness'].toString()),
          if (address.isNotEmpty) _detailRow('ADDRESS', address),
          if (legal?['gst'] != null && (legal!['gst'] as String).isNotEmpty)
            _detailRow('GST', legal['gst']!),
          if (legal?['fssai'] != null && (legal!['fssai'] as String).isNotEmpty)
            _detailRow('FSSAI', legal['fssai']!),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label,
                style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF64748B),
                    letterSpacing: 0.8)),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ── FAQ ───────────────────────────────────────────────────────────────────────

  Widget _buildFaq() {
    const faqs = [
      (
        'How long does verification take?',
        'Most applications are reviewed within 24–48 hours. Complex cases (missing GST verification, unclear documents) may take up to 72 hours.'
      ),
      (
        'What if my application is rejected?',
        'You will receive a rejection reason. Update the required information and resubmit your application using the "Update & Resubmit" button.'
      ),
      (
        'Can I start adding products before approval?',
        'No, product listing is available only after your application is approved. However, you can prepare your catalog in advance.'
      ),
      (
        'Will my data be saved if I close this page?',
        'Yes, all submitted information is securely saved on our servers. Your application status is retained between sessions.'
      ),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.help_outline_rounded, color: Color(0xFF60A5FA), size: 20),
              SizedBox(width: 8),
              Text('Frequently Asked Questions',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white)),
            ],
          ),
          const SizedBox(height: 12),
          ...faqs.map((faq) => _buildFaqTile(faq.$1, faq.$2)),
        ],
      ),
    );
  }

  Widget _buildFaqTile(String question, String answer) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 12),
        title: Text(question,
            style: const TextStyle(
                fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white)),
        iconColor: const Color(0xFF64748B),
        collapsedIconColor: const Color(0xFF64748B),
        children: [
          Text(answer,
              style: const TextStyle(
                  fontSize: 13, color: Color(0xFF94A3B8), height: 1.5)),
        ],
      ),
    );
  }
}
