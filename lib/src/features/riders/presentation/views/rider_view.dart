import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../controllers/rider_controller.dart';
import 'package:greenwashco_vendor/core/constants/app_colors.dart';
import 'package:greenwashco_vendor/core/constants/app_radius.dart';
import 'package:greenwashco_vendor/core/utils/safe_nav.dart';

class RiderView extends ConsumerWidget {
  const RiderView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(riderControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 14, 24, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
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
                          'Rider Management',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 22,
                            color: AppColors.textPrimary,
                            letterSpacing: -0.5,
                          ),
                        ),
                        Text(
                          'Manage your delivery fleet',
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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: _buildSummaryStats(state),
            ),
            // Subtle refresh bar while updating/deleting
            if (state.isLoading && state.riders.isNotEmpty)
              const LinearProgressIndicator(
                color: AppColors.primary,
                backgroundColor: AppColors.primaryLight,
                minHeight: 2,
              ),
            Expanded(
              child: state.isLoading && state.riders.isEmpty
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () =>
                          ref.read(riderControllerProvider.notifier).refresh(),
                      child: state.riders.isEmpty
                          ? _buildEmptyState(context, state)
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                              itemCount: state.riders.length,
                              itemBuilder: (context, index) {
                                final rider = state.riders[index];
                                return _buildRiderCard(context, ref, rider);
                              },
                            ),
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddRiderDialog(context),
        backgroundColor: AppColors.primary,
        elevation: 4,
        icon: const Icon(Icons.add_circle_outline_rounded, color: Colors.white),
        label: const Text(
          'NEW RIDER',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryStats(RiderState state) {
    final total = state.riders.length;
    final activeCount = total > 0 ? (total * 0.8).ceil() : 0;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildStatCard(
          'TOTAL',
          '$total',
          Icons.people_rounded,
          AppColors.primaryMid,
        ),
        _buildStatCard(
          'ACTIVE',
          '$activeCount',
          Icons.verified_user_rounded,
          const Color(0xFF22C55E),
        ),
        _buildStatCard(
          'OFFLINE',
          '${total - activeCount}',
          Icons.offline_bolt_rounded,
          const Color(0xFF64748B),
        ),
        _buildStatCard(
          'TRIPS',
          '24',
          Icons.map_rounded,
          const Color(0xFFF59E0B),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withValues(alpha: 0.1), width: 1.5),
          ),
          child: Icon(icon, color: color, size: 26),
        ),
        const SizedBox(height: 10),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: AppColors.slate800,
            letterSpacing: -0.5,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF94A3B8),
            fontSize: 8,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.8,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context, RiderState state) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 100),
          Icon(
            Icons.directions_bike_outlined,
            size: 80,
            color: Colors.grey.shade300,
          ),
          const SizedBox(height: 16),
          const Text(
            'No riders found',
            style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Add pickup & delivery riders to start assigning orders',
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildRiderCard(BuildContext context, WidgetRef ref, dynamic rider) {
    final user = rider['user'] ?? rider;
    final name = (user['name'] ?? 'Rider').toString();
    final rawEmail = (user['email'] ?? rider['email'] ?? '').toString();
    // System-generated emails look like "rider_XXXXX@greenwashco.in" — hide them
    final isSystemEmail =
        (rawEmail.startsWith('rider_') && (rawEmail.endsWith('@difwa.com') || rawEmail.endsWith('@greenwashco.in'))) ||
        rawEmail.isEmpty;
    final displayEmail = isSystemEmail ? null : rawEmail;
    final phone = (user['phone'] ?? user['phoneNumber'] ?? 'N/A').toString();
    final vehicleDetails = rider['vehicleDetails'] ?? {};
    final vehicle =
        (vehicleDetails['vehicleType'] ?? rider['vehicleType'] ?? 'Bike')
            .toString();
    final plate =
        (vehicleDetails['plateNumber'] ??
                rider['vehicleNumber'] ??
                rider['plateNumber'] ??
                'N/A')
            .toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppRadius.xl3Br,
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : 'R',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (displayEmail != null)
                      Text(
                        displayEmail,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      )
                    else
                      Text(
                        phone,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => _showEditRiderDialog(context, rider),
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.edit_outlined,
                    size: 16,
                    color: AppColors.primaryMid,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                onPressed: () => _showDeleteConfirmation(
                  context,
                  ref,
                  rider['_id'] ?? rider['id'],
                ),
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.errorLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.delete_outline,
                    color: AppColors.error,
                    size: 16,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 24, color: AppColors.slate100),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildInfoItem(Icons.directions_bike_rounded, 'VEHICLE', vehicle),
              _buildInfoItem(Icons.numbers_rounded, 'PLATE', plate),
              _buildInfoItem(Icons.phone_iphone_rounded, 'PHONE', phone),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 12, color: const Color(0xFF94A3B8)),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFF94A3B8),
                fontSize: 9,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13,
            color: AppColors.slate800,
          ),
        ),
      ],
    );
  }

  void _showAddRiderDialog(BuildContext context) {
    SafeNav.showSheet(
      context,
      (context) => const _AddRiderModal(),
      key: 'AddRiderModal_new',
    );
  }

  void _showEditRiderDialog(BuildContext context, dynamic rider) {
    final riderId = rider['_id'] ?? rider['id'] ?? 'unknown';
    SafeNav.showSheet(
      context,
      (context) => _EditRiderModal(rider: rider),
      key: 'EditRiderModal_$riderId',
    );
  }

  void _showDeleteConfirmation(BuildContext context, WidgetRef ref, String id) {
    SafeNav.showDlg(
      context,
      (ctx) => _DeleteRiderDialog(riderId: id),
      key: 'DeleteRiderDialog_$id',
    );
  }
}

// Reusable Indian vehicle registration validator
// Format: 2 letters + 1-2 digits + 1-3 letters + 4 digits  e.g. UP32AB1234
// final _plateRegex = RegExp(r'^[A-Z]{2}[0-9]{1,2}[A-Z]{1,3}[0-9]{4}$');

// String? _validatePlateNumber(String? v, {required bool required}) {
//   final val = (v ?? '').replaceAll(' ', '').toUpperCase();
//   if (val.isEmpty) {
//     return required ? 'Vehicle number is required' : null;
//   }
//   if (!_plateRegex.hasMatch(val)) {
//     return 'Please enter a valid vehicle registration number.\nExample: UP32AB1234';
//   }
//   return null;
// }

class _DeleteRiderDialog extends ConsumerStatefulWidget {
  final String riderId;
  const _DeleteRiderDialog({required this.riderId});

  @override
  ConsumerState<_DeleteRiderDialog> createState() => _DeleteRiderDialogState();
}

class _DeleteRiderDialogState extends ConsumerState<_DeleteRiderDialog> {
  bool _isDeleting = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: AppRadius.xl3Br),
      title: const Text(
        'Delete Rider',
        style: TextStyle(fontWeight: FontWeight.w900),
      ),
      content: const Text(
        'Are you sure you want to remove this delivery personnel from your team?',
      ),
      actions: [
        TextButton(
          onPressed: _isDeleting ? null : () => Navigator.pop(context),
          child: const Text(
            'CANCEL',
            style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
          ),
        ),
        TextButton(
          onPressed: _isDeleting
              ? null
              : () async {
                  setState(() => _isDeleting = true);
                  final nav = Navigator.of(context);
                  final messenger = ScaffoldMessenger.of(context);
                  final success = await ref
                      .read(riderControllerProvider.notifier)
                      .deleteRider(widget.riderId);
                  if (!mounted) return;
                  nav.pop();
                  if (success) {
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text('Rider deleted successfully'),
                        backgroundColor: AppColors.success,
                      ),
                    );
                  } else {
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text('Failed to delete rider'),
                        backgroundColor: AppColors.error,
                      ),
                    );
                  }
                },
          child: _isDeleting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.error,
                  ),
                )
              : const Text(
                  'DELETE',
                  style: TextStyle(
                    color: AppColors.error,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ),
      ],
    );
  }
}

class _EditRiderModal extends ConsumerStatefulWidget {
  final dynamic rider;
  const _EditRiderModal({required this.rider});

  @override
  ConsumerState<_EditRiderModal> createState() => _EditRiderModalState();
}

class _EditRiderModalState extends ConsumerState<_EditRiderModal> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _plateController;
  late String _selectedVehicleType;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    debugPrint('RIDER VIEW EDIT MODAL - widget.rider: ${widget.rider}');
    final user = widget.rider['user'] ?? widget.rider;
    debugPrint('RIDER VIEW EDIT MODAL - parsed user: $user');
    _nameController = TextEditingController(
      text: (user['name'] ?? user['fullName'] ?? '').toString(),
    );

    // Normalize phone number to 10 digits
    String rawPhone = (user['phone'] ?? user['phoneNumber'] ?? '').toString();
    if (rawPhone.startsWith('+91')) rawPhone = rawPhone.substring(3);
    if (rawPhone.startsWith('91') && rawPhone.length == 12) {
      rawPhone = rawPhone.substring(2);
    }
    _phoneController = TextEditingController(text: rawPhone);

    final vehicleDetails = widget.rider['vehicleDetails'] ?? {};
    _plateController = TextEditingController(
      text:
          (vehicleDetails['plateNumber'] ??
                  widget.rider['plateNumber'] ??
                  widget.rider['vehicleNumber'] ??
                  '')
              .toString(),
    );

    final rawVehicleType =
        (vehicleDetails['vehicleType'] ?? widget.rider['vehicleType'] ?? 'Bike')
            .toString();
    String sanitizedVehicleType = 'Bike';
    if (rawVehicleType.isNotEmpty) {
      final capitalized =
          rawVehicleType[0].toUpperCase() +
          rawVehicleType.substring(1).toLowerCase();
      if (['Bike', 'Scooter', 'Cycle', 'Other'].contains(capitalized)) {
        sanitizedVehicleType = capitalized;
      }
    }
    _selectedVehicleType = sanitizedVehicleType;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _plateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.8,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        children: [
          // Header with Gradient
          Container(
            height: 140,
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFE0F2FE), Color(0xFFFFEDD5)],
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            ),
            child: Stack(
              children: [
                Positioned(
                  right: 20,
                  top: 20,
                  child: IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Color(0xFF64748B)),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.5),
                    ),
                  ),
                ),
                Positioned(
                  left: 24,
                  bottom: -30,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: AppRadius.xl3Br,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 15,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.group_rounded,
                      size: 40,
                      color: Color(0xFF2563EB),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _nameController.text.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const Text(
                        'Rider Profile',
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w500,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        side: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          color: AppColors.slate800,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _isSaving ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Save',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(
                            'FULL NAME',
                            'Rider Name',
                            Icons.person_outline_rounded,
                            _nameController,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'VEHICLE TYPE',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF94A3B8),
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 8),
                              DropdownButtonFormField<String>(
                                initialValue: _selectedVehicleType,
                                items: ['Bike', 'Scooter', 'Cycle', 'Other']
                                    .map(
                                      (type) => DropdownMenuItem(
                                        value: type,
                                        child: Text(type),
                                      ),
                                    )
                                    .toList(),
                                onChanged: _isSaving
                                    ? null
                                    : (v) => setState(() {
                                        _selectedVehicleType = v ?? 'Bike';
                                        if (![
                                          'Bike',
                                          'Scooter',
                                        ].contains(_selectedVehicleType)) {
                                          _plateController.clear();
                                        }
                                      }),
                                decoration: InputDecoration(
                                  prefixIcon: const Icon(
                                    Icons.directions_bike_rounded,
                                    size: 20,
                                  ),
                                  filled: true,
                                  fillColor: const Color(0xFFF8FAFC),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: BorderSide(
                                      color: AppColors.primary.withValues(
                                        alpha: 0.2,
                                      ),
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: BorderSide(
                                      color: AppColors.primary.withValues(
                                        alpha: 0.1,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    if (['Bike', 'Scooter'].contains(_selectedVehicleType))
                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField(
                              'PHONE NUMBER',
                              '8910101012',
                              Icons.phone_android_rounded,
                              _phoneController,
                              keyboardType: TextInputType.phone,
                              maxLength: 10,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildTextField(
                              'PLATE NUMBER',
                              'UP32AB1234',
                              Icons.credit_card_rounded,
                              _plateController,
                            ),
                          ),
                        ],
                      )
                    else
                      _buildTextField(
                        'PHONE NUMBER',
                        '8910101012',
                        Icons.phone_android_rounded,
                        _phoneController,
                        keyboardType: TextInputType.phone,
                        maxLength: 10,
                      ),
                    const SizedBox(height: 40),
                    const Divider(color: Color(0xFFF1F5F9)),
                    const SizedBox(height: 16),
                    Text(
                      'Registered on April 3, 2026',
                      style: TextStyle(
                        color: Colors.grey.shade400,
                        fontSize: 11,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    String phone = _phoneController.text.trim();
    if (phone.length == 10) phone = '+91$phone';

    String name = _nameController.text.trim();
    name = name
        .split(' ')
        .map(
          (w) =>
              w.isEmpty ? w : w[0].toUpperCase() + w.substring(1).toLowerCase(),
        )
        .join(' ');

    final data = {
      'name': name,
      'phone': phone,
      'vehicleType': _selectedVehicleType,
      'plateNumber': _plateController.text.trim().toUpperCase(),
    };

    final id = widget.rider['_id'] ?? widget.rider['id'];
    final success = await ref
        .read(riderControllerProvider.notifier)
        .updateRider(id, data);

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      nav.pop();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Rider updated successfully'),
          backgroundColor: AppColors.success,
        ),
      );
    } else {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Failed to update rider'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Widget _buildTextField(
    String label,
    String hint,
    IconData icon,
    TextEditingController controller, {
    TextInputType? keyboardType,
    int? maxLength,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w900,
            color: Color(0xFF94A3B8),
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          enabled: !_isSaving,
          keyboardType: keyboardType,
          maxLength: maxLength,
          style: const TextStyle(fontWeight: FontWeight.bold),
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, size: 20),
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: AppColors.primary.withValues(alpha: 0.2),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: AppColors.primary.withValues(alpha: 0.1),
              ),
            ),
            counterText: '',
          ),
          validator: (v) {
            // Email is optional in edit — only validate if something is entered
            if (label == 'EMAIL ADDRESS') {
              if (v != null && v.trim().isNotEmpty && !v.contains('@')) {
                return 'Enter a valid email';
              }
              return null;
            }
            if (v == null || v.trim().isEmpty) return 'Required';
            if (label == 'PHONE NUMBER' && v.trim().length != 10) {
              return 'Must be 10 digits';
            }
            return null;
          },
        ),
      ],
    );
  }
}

class _AddRiderModal extends ConsumerStatefulWidget {
  const _AddRiderModal();

  @override
  ConsumerState<_AddRiderModal> createState() => _AddRiderModalState();
}

class _AddRiderModalState extends ConsumerState<_AddRiderModal> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _plateController = TextEditingController();
  String _selectedVehicleType = 'Bike';
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _plateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 32,
        left: 24,
        right: 24,
        top: 32,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Add Rider',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Enter rider details to create a new profile',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 32),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    _buildTextField(
                      'Full Name',
                      'Enter rider name',
                      Icons.person_outline,
                      _nameController,
                    ),
                    const SizedBox(height: 20),
                    _buildTextField(
                      'Phone Number',
                      '8910101012',
                      Icons.phone_outlined,
                      _phoneController,
                      keyboardType: TextInputType.phone,
                      maxLength: 10,
                    ),
                    const SizedBox(height: 20),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Vehicle Type',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedVehicleType,
                          items: ['Bike', 'Scooter', 'Cycle', 'Other']
                              .map(
                                (type) => DropdownMenuItem(
                                  value: type,
                                  child: Text(type),
                                ),
                              )
                              .toList(),
                          onChanged: _isSaving
                              ? null
                              : (v) => setState(
                                  () => _selectedVehicleType = v ?? 'Bike',
                                ),
                          decoration: InputDecoration(
                            prefixIcon: const Icon(
                              Icons.directions_bike,
                              size: 20,
                            ),
                            filled: true,
                            fillColor: const Color(0xFFF8FAFC),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _buildTextField(
                      'Plate Number',
                      'KA 01 XX 0000',
                      Icons.numbers_outlined,
                      _plateController,
                    ),
                    const SizedBox(height: 40),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: _isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'CREATE RIDER',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    String phone = _phoneController.text.trim();
    if (phone.length == 10) phone = '+91$phone';

    String name = _nameController.text.trim();
    name = name
        .split(' ')
        .map(
          (w) =>
              w.isEmpty ? w : w[0].toUpperCase() + w.substring(1).toLowerCase(),
        )
        .join(' ');

    final data = {
      'name': name,
      'phone': phone,
      'vehicleType': _selectedVehicleType,
      'plateNumber': _plateController.text.trim().toUpperCase(),
    };

    final success = await ref
        .read(riderControllerProvider.notifier)
        .createRider(data);

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      nav.pop();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Rider created successfully'),
          backgroundColor: AppColors.success,
        ),
      );
    } else {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Failed to create rider'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Widget _buildTextField(
    String label,
    String hint,
    IconData icon,
    TextEditingController controller, {
    bool obscure = false,
    TextInputType? keyboardType,
    int? maxLength,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          enabled: !_isSaving,
          obscureText: obscure,
          keyboardType: keyboardType,
          maxLength: maxLength,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, size: 20),
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            counterText: '',
          ),
          validator: (v) {
            if (v == null || v.isEmpty) return 'Required';
            if (label == 'Phone Number' && v.length != 10) {
              return 'Must be 10 digits';
            }
            return null;
          },
        ),
      ],
    );
  }
}
