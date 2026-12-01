import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:greenwashco_vendor/core/constants/app_colors.dart';
import 'package:greenwashco_vendor/core/constants/app_radius.dart';
import 'package:greenwashco_vendor/core/widgets/app_snack_bar.dart';
import '../controllers/profile_controller.dart';
import 'package:greenwashco_vendor/src/features/auth/presentation/controllers/auth_controller.dart';
import 'dart:ui' show PathMetric;
import 'package:image_picker/image_picker.dart';
import 'package:dio/dio.dart';
import 'package:greenwashco_vendor/core/api/api_client.dart';

class StoreSettingsView extends ConsumerStatefulWidget {
  const StoreSettingsView({super.key});

  @override
  ConsumerState<StoreSettingsView> createState() => _StoreSettingsViewState();
}

class _StoreSettingsViewState extends ConsumerState<StoreSettingsView> {
  String? _bannerUrl;
  bool _isUploading = false;
  List<Map<String, dynamic>> _localSlabs = [];
  bool _slabsInitialized = false;
  int _localMaxKm = 30;
  bool _savingDelivery = false;
  bool _isFetchingLocation = false;

  late final TextEditingController _nameController;
  late final TextEditingController _legalNameController;
  late final TextEditingController _whatsappController;
  late final TextEditingController _emailController;
  late final TextEditingController _addressController;
  late final TextEditingController _cityController;
  late final TextEditingController _pincodeController;
  late final TextEditingController _customSlotController;
  late final TextEditingController _maxKmController;

  bool _isWeatherSurgeEnabled = false;
  bool _isNightSurgeEnabled = false;
  bool _isFloorChargeEnabled = false;

  late final TextEditingController _bottleDepositController;
  late final TextEditingController _machineCountController;
  late final TextEditingController _rainChargeController;
  late final TextEditingController _sunnyChargeController;
  late final TextEditingController _nightChargeController;
  late final TextEditingController _nightStartHourController;
  late final TextEditingController _nightEndHourController;
  late final TextEditingController _liftChargeController;

  final List<String> _allServiceTypes = [
    'Wash & Fold',
    'Dry Clean',
    'Iron Only',
    'Express Wash',
  ];
  List<String> _acceptedServiceTypes = [];

  List<Map<String, dynamic>> _stairSlabsList = [];

  final List<String> _defaultSlots = [
    "8-9 AM",
    "9-10 AM",
    "10-11 AM",
    "11 AM-12 PM",
    "12-1 PM",
    "1-2 PM",
    "2-3 PM",
    "3-4 PM",
    "4-5 PM",
    "5-6 PM",
    "6-7 PM",
    "7-8 PM",
    "8-9 PM",
    "9-10 PM",
    "10-11 PM",
  ];

  // final List<String> _selectedSlots = [];

  @override
  void initState() {
    super.initState();
    final profileState = ref.read(profileControllerProvider);
    final user = ref.read(authControllerProvider).user;
    final biz = user?.businessDetails ?? {};
    final loc = biz['location'] ?? {};

    final existingProfileState = ref.read(profileControllerProvider);

    _nameController = TextEditingController(
      text:
          profileState.storeDisplayName ??
          biz['storeDisplayName'] ??
          user?.shopName ??
          '',
    );
    _legalNameController = TextEditingController(
      text:
          profileState.businessName ?? biz['businessName'] ?? user?.name ?? '',
    );
    _whatsappController = TextEditingController(
      text:
          (existingProfileState.whatsappNumber ??
                  biz['whatsappNumber'] ??
                  user?.businessDetails?['whatsappNumber'] ??
                  '')
              .toString(),
    );
    _emailController = TextEditingController(
      text: existingProfileState.email ?? user?.email ?? '',
    );
    _addressController = TextEditingController(
      text: existingProfileState.address ?? loc['address'] ?? '',
    );
    _cityController = TextEditingController(
      text: existingProfileState.city ?? loc['city'] ?? '',
    );
    _pincodeController = TextEditingController(
      text: existingProfileState.pincode ?? loc['pincode'] ?? '',
    );
    _customSlotController = TextEditingController();
    _maxKmController = TextEditingController(text: '30');
    _bottleDepositController = TextEditingController();
    _machineCountController = TextEditingController();
    _rainChargeController = TextEditingController();
    _sunnyChargeController = TextEditingController();
    _nightChargeController = TextEditingController();
    _nightStartHourController = TextEditingController();
    _nightEndHourController = TextEditingController();
    _liftChargeController = TextEditingController();
    _bannerUrl =
        existingProfileState.storeImage ??
        biz['storeImage'] as String? ??
        user?.avatar;

    Future.microtask(() => _fetchCapacitySettings());

    ref.listenManual(profileControllerProvider, (previous, next) {
      if (next.isLoading) return;

      if (next.businessName != null &&
          next.businessName != previous?.businessName) {
        _legalNameController.text = next.businessName!;
      }
      if (next.storeDisplayName != null &&
          next.storeDisplayName != previous?.storeDisplayName) {
        _nameController.text = next.storeDisplayName!;
      }
      if (next.whatsappNumber != null &&
          next.whatsappNumber != previous?.whatsappNumber) {
        _whatsappController.text = next.whatsappNumber!;
      }
      if (next.email != null && next.email != previous?.email) {
        _emailController.text = next.email!;
      }
      if (next.address != null && next.address != previous?.address) {
        _addressController.text = next.address!;
      }
      if (next.city != null && next.city != previous?.city) {
        _cityController.text = next.city!;
      }
      if (next.pincode != null && next.pincode != previous?.pincode) {
        _pincodeController.text = next.pincode!;
      }
      if (next.storeImage != previous?.storeImage && !next.isUpdating) {
        if (mounted) setState(() => _bannerUrl = next.storeImage);
      }
      // Init local slabs once after first fetch
      if (!_slabsInitialized &&
          next.hasDeliveryPermission &&
          next.deliverySlabs.isNotEmpty) {
        setState(() {
          _localSlabs = List<Map<String, dynamic>>.from(next.deliverySlabs);
          _localMaxKm = next.maxDeliveryKm;
          _maxKmController.text = _localMaxKm.toString();
          _slabsInitialized = true;
        });
      }
      if (next.hasDeliveryPermission &&
          !_slabsInitialized &&
          previous == null) {
        setState(() {
          _localMaxKm = next.maxDeliveryKm;
          _maxKmController.text = _localMaxKm.toString();
        });
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _legalNameController.dispose();
    _whatsappController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _pincodeController.dispose();
    _customSlotController.dispose();
    _maxKmController.dispose();
    _bottleDepositController.dispose();
    _machineCountController.dispose();
    _rainChargeController.dispose();
    _sunnyChargeController.dispose();
    _nightChargeController.dispose();
    _nightStartHourController.dispose();
    _nightEndHourController.dispose();
    _liftChargeController.dispose();
    super.dispose();
  }

  Future<void> _fetchCapacitySettings() async {
    if (!mounted) return;
    try {
      final apiClient = ref.read(apiClientProvider);
      final res = await apiClient.get('/retailer/profile');
      if (res['success'] == true && res['data'] != null) {
        final data = res['data'];
        final capacity = data['processingCapacityKgPerDay'];
        if (capacity != null) {
          _bottleDepositController.text = capacity.toString();
        }
        final machines = data['machineCount'];
        if (machines != null) {
          _machineCountController.text = machines.toString();
        }
        final serviceTypes = data['acceptedServiceTypes'];
        if (serviceTypes is List) {
          setState(() {
            _acceptedServiceTypes = serviceTypes.cast<String>();
          });
        }

        final cc = data['climateCharges'] ?? {};
        final fc = data['floorCharges'] ?? {};

        _rainChargeController.text = (cc['rainCharge'] ?? '').toString();
        _sunnyChargeController.text = (cc['sunnyCharge'] ?? '').toString();
        _nightChargeController.text = (cc['nightCharge'] ?? '').toString();
        _nightStartHourController.text = (cc['nightStartHour'] ?? '21').toString();
        _nightEndHourController.text = (cc['nightEndHour'] ?? '5').toString();

        _liftChargeController.text = (fc['liftCharge'] ?? '').toString();

        final slabs = fc['stairSlabs'] as List? ?? [];
        _stairSlabsList = slabs
            .map((s) => {'floor': s['floor'], 'charge': s['charge']})
            .toList();

        setState(() {
          _isWeatherSurgeEnabled = cc['isWeatherSurgeEnabled'] == true;
          _isNightSurgeEnabled = cc['isNightSurgeEnabled'] == true;
          _isFloorChargeEnabled = fc['isFloorChargeEnabled'] == true;
        });
      }
    } catch (e) {
      debugPrint('Error fetching capacity/surcharge settings: $e');
    }
  }

  Future<bool> _saveCapacitySettings() async {
    try {
      final apiClient = ref.read(apiClientProvider);
      final text = _bottleDepositController.text.trim();
      final machineText = _machineCountController.text.trim();
      final body = {
        'processingCapacityKgPerDay': text.isEmpty ? null : double.tryParse(text),
        'machineCount': machineText.isEmpty ? null : int.tryParse(machineText),
        'acceptedServiceTypes': _acceptedServiceTypes,
        'climateCharges': {
          'isWeatherSurgeEnabled': _isWeatherSurgeEnabled,
          'isNightSurgeEnabled': _isNightSurgeEnabled,
          'rainCharge': double.tryParse(_rainChargeController.text) ?? 0.0,
          'sunnyCharge': double.tryParse(_sunnyChargeController.text) ?? 0.0,
          'nightCharge': double.tryParse(_nightChargeController.text) ?? 0.0,
          'nightStartHour': int.tryParse(_nightStartHourController.text) ?? 21,
          'nightEndHour': int.tryParse(_nightEndHourController.text) ?? 5,
        },
        'floorCharges': {
          'isFloorChargeEnabled': _isFloorChargeEnabled,
          'liftCharge': double.tryParse(_liftChargeController.text) ?? 0.0,
          'stairSlabs': _stairSlabsList
              .map(
                (s) => {
                  'floor': int.tryParse(s['floor'].toString()) ?? 0,
                  'charge': double.tryParse(s['charge'].toString()) ?? 0.0,
                },
              )
              .toList(),
        },
      };
      final res = await apiClient.put('/retailer/profile', data: body);
      return res != null && res['success'] == true;
    } catch (e) {
      debugPrint('Error saving capacity/surcharge settings: $e');
      return false;
    }
  }

  Future<void> _pickCustomSlot() async {
    final startTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      helpText: 'Select Start Time',
    );
    if (startTime == null) return;
    if (!mounted) return;

    final endTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: (startTime.hour + 1) % 24,
        minute: startTime.minute,
      ),
      helpText: 'Select End Time',
    );
    if (endTime == null) return;
    if (!mounted) return;

    final startStr = startTime.format(context);
    final endStr = endTime.format(context);

    // Format slightly nicer if possible
    final startFormatted = startStr.replaceAll(' AM', '').replaceAll(' PM', '');
    final combined = '$startFormatted-$endStr';

    setState(() {
      _customSlotController.text = combined;
    });
  }

  Future<void> _pickAndUploadBanner() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (pickedFile == null) return;

    setState(() => _isUploading = true);
    try {
      final apiClient = ref.read(apiClientProvider);
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          pickedFile.path,
          filename: pickedFile.name,
        ),
      });
      final uploadRes = await apiClient.postMultipart(
        '/upload/image',
        data: formData,
      );
      final rawUrl = uploadRes['url'] ?? uploadRes['data'];
      final imageUrl = rawUrl is String
          ? rawUrl
          : (rawUrl as Map?)?['url'] as String?;
      setState(() => _bannerUrl = imageUrl);
      if (mounted) {
        _showSnack(
          'Banner uploaded! Save changes to apply.',
          AppColors.success,
        );
      }
    } catch (e) {
      if (mounted) _showSnack('Failed to upload banner: $e', AppColors.error);
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _showSnack(String msg, Color color) {
    if (color == AppColors.error) {
      AppSnackBar.error(context, msg);
    } else {
      AppSnackBar.success(context, msg);
    }
  }

  Future<void> _handleSave() async {
    final profileNotifier = ref.read(profileControllerProvider.notifier);

    final profileData = {
      'businessName': _legalNameController.text.trim(),
      'storeDisplayName': _nameController.text.trim(),
      'businessType': 'retailer',
      'storeImage': _bannerUrl,
      'whatsappNumber': _whatsappController.text.trim(),
      'email': _emailController.text.trim(),
      'address': _addressController.text.trim(),
      'city': _cityController.text.trim(),
      'pincode': _pincodeController.text.trim(),
      'state': ref.read(profileControllerProvider).stateName,
      'landmark': ref.read(profileControllerProvider).landmark,
      'coordinates': ref.read(profileControllerProvider).location,
      'deliverySlots': ref.read(profileControllerProvider).deliverySlots,
    };

    await profileNotifier.updateProfile(profileData);
    if (!mounted) return;
    final freshState = ref.read(profileControllerProvider);
    if (freshState.error == null) {
      final capacitySaved = await _saveCapacitySettings();
      if (!mounted) return;
      if (capacitySaved) {
        _showSnack('Settings saved successfully!', AppColors.success);
        Navigator.pop(context);
      } else {
        _showSnack(
          'Store details saved, but capacity/surcharge settings failed to save. Please try again.',
          AppColors.error,
        );
      }
    } else {
      _showSnack(freshState.error!, AppColors.error);
    }
  }

  Future<void> _handleSaveDelivery() async {
    final highestMax = _localSlabs.fold<num>(
      0,
      (m, s) => s['maxKm'] > m ? s['maxKm'] : m,
    );
    for (final s in _localSlabs) {
      if ((s['minKm'] as num) >= (s['maxKm'] as num)) {
        _showSnack(
          "Each slab's Min km must be less than Max km",
          AppColors.error,
        );
        return;
      }
      if ((s['charge'] as num) < 0) {
        _showSnack("Charge cannot be negative", AppColors.error);
        return;
      }
    }
    if (highestMax > _localMaxKm) {
      _showSnack(
        'Slabs go up to $highestMax km, more than max $_localMaxKm km.',
        AppColors.error,
      );
      return;
    }

    setState(() => _savingDelivery = true);
    try {
      await ref
          .read(profileControllerProvider.notifier)
          .updateDeliveryCharges(_localSlabs, _localMaxKm);
      if (!mounted) return;
      _showSnack('Delivery charges saved!', AppColors.success);
    } catch (e) {
      if (mounted) {
        _showSnack('Failed to save delivery charges', AppColors.error);
      }
    } finally {
      if (mounted) setState(() => _savingDelivery = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(profileControllerProvider);
    final profileNotifier = ref.read(profileControllerProvider.notifier);

    // Init slabs from state the first time they're available
    if (!_slabsInitialized &&
        profileState.hasDeliveryPermission &&
        profileState.deliverySlabs.isNotEmpty) {
      _localSlabs = List<Map<String, dynamic>>.from(profileState.deliverySlabs);
      _localMaxKm = profileState.maxDeliveryKm;
      _maxKmController.text = _localMaxKm.toString();
      _slabsInitialized = true;
    }

    if (profileState.isLoading && profileState.address == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (profileState.error != null && profileState.address == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: AppColors.error),
              const SizedBox(height: 16),
              Text('Failed to load profile: ${profileState.error}'),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: profileNotifier.fetchProfile,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
          children: [
            // ── Header ──────────────────────────────────────────────────────
            Row(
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
                        'Store Settings',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 22,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.5,
                        ),
                      ),
                      Text(
                        'Update profile & preferences',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 40,
                  child: ElevatedButton.icon(
                    onPressed: profileState.isUpdating ? null : _handleSave,
                    icon: profileState.isUpdating
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.save_outlined, size: 16),
                    label: Text(
                      profileState.isUpdating ? 'Saving...' : 'Save Changes',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 40),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // ── Shop Information ─────────────────────────────────────────────
            _SectionCard(
              icon: Icons.storefront_outlined,
              iconColor: AppColors.primary,
              iconBg: AppColors.primary.withValues(alpha: 0.1),
              title: 'Shop Information',
              children: [
                _buildField(
                  'Store Display Name',
                  _nameController,
                  readOnly: false,
                  hint: 'e.g. GreenWash Laundry Shop',
                ),
                const SizedBox(height: 14),
                _buildField(
                  'Legal Business Name',
                  _legalNameController,
                  readOnly: true,
                ),
                const SizedBox(height: 14),
                _buildField(
                  'WhatsApp Number',
                  _whatsappController,
                  readOnly: false,
                  keyboardType: TextInputType.phone,
                  hint: '+91 98989 89898',
                  prefixIcon: const Icon(
                    Icons.phone_outlined,
                    size: 16,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 14),
                _buildField(
                  'Support Email',
                  _emailController,
                  readOnly: true,
                  prefixIcon: const Icon(
                    Icons.mail_outline,
                    size: 16,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 14),
                const SizedBox(height: 14),
                _buildField(
                  'Daily Processing Capacity (kg)',
                  _bottleDepositController,
                  readOnly: false,
                  keyboardType: TextInputType.number,
                  hint: 'e.g. 100',
                  prefixIcon: const Icon(
                    Icons.local_laundry_service_outlined,
                    size: 16,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Max garment weight your shop can process per day. '
                  'Used to auto-pause new pickups when at capacity.',
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
                const SizedBox(height: 14),
                _buildField(
                  'Number of Machines',
                  _machineCountController,
                  readOnly: false,
                  keyboardType: TextInputType.number,
                  hint: 'e.g. 3',
                  prefixIcon: const Icon(
                    Icons.local_laundry_service,
                    size: 16,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Accepted Service Types',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _allServiceTypes.map((type) {
                    final selected = _acceptedServiceTypes.contains(type);
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          if (selected) {
                            _acceptedServiceTypes.remove(type);
                          } else {
                            _acceptedServiceTypes.add(type);
                          }
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: selected
                              ? const Color(0xFF2E7D32)
                              : const Color(0xFFF1F8E9),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: selected
                                ? const Color(0xFF2E7D32)
                                : const Color(0xFFB0BEC5),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          type,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: selected ? Colors.white : Colors.black87,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── Delivery Surcharges ──────────────────────────────────────────
            _SectionCard(
              icon: Icons.delivery_dining_outlined,
              iconColor: Colors.blue,
              iconBg: Colors.blue[50] ?? const Color(0xFFE3F2FD),
              title: 'Delivery Surcharges',
              subtitle:
                  'Configure weather, night, and building floor surcharge rules.',
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Enable Weather Surge',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                  subtitle: const Text(
                    'Charge extra for deliveries during rain.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  value: _isWeatherSurgeEnabled,
                  onChanged: (val) =>
                      setState(() => _isWeatherSurgeEnabled = val),
                  activeThumbColor: Theme.of(context).primaryColor,
                ),
                if (_isWeatherSurgeEnabled) ...[
                  const SizedBox(height: 10),
                  _buildField(
                    'Rain Charge (₹)',
                    _rainChargeController,
                    readOnly: false,
                    keyboardType: TextInputType.number,
                    hint: 'e.g. 20',
                  ),
                ],
                const Divider(height: 24),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Enable Night Surge',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                  subtitle: const Text(
                    'Charge extra for late-night deliveries.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  value: _isNightSurgeEnabled,
                  onChanged: (val) =>
                      setState(() => _isNightSurgeEnabled = val),
                  activeThumbColor: Theme.of(context).primaryColor,
                ),
                if (_isNightSurgeEnabled) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _buildField(
                          'Night Charge (₹)',
                          _nightChargeController,
                          readOnly: false,
                          keyboardType: TextInputType.number,
                          hint: 'e.g. 30',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildField(
                          'Start Hour (24h)',
                          _nightStartHourController,
                          readOnly: false,
                          keyboardType: TextInputType.number,
                          hint: 'e.g. 21',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildField(
                          'End Hour (24h)',
                          _nightEndHourController,
                          readOnly: false,
                          keyboardType: TextInputType.number,
                          hint: 'e.g. 5',
                        ),
                      ),
                    ],
                  ),
                ],
                const Divider(height: 24),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Enable Building Floor Charge',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                  subtitle: const Text(
                    'Charge based on lift availability and stairs climbed.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  value: _isFloorChargeEnabled,
                  onChanged: (val) =>
                      setState(() => _isFloorChargeEnabled = val),
                  activeThumbColor: Theme.of(context).primaryColor,
                ),
                if (_isFloorChargeEnabled) ...[
                  const SizedBox(height: 10),
                  _buildField(
                    'Flat Lift Charge (₹)',
                    _liftChargeController,
                    readOnly: false,
                    keyboardType: TextInputType.number,
                    hint: 'e.g. 5',
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Stairs Slabs (Charges per floor if no lift):',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  if (_stairSlabsList.isEmpty)
                    const Text(
                      '⚠️ No stair slabs added. All floors without a lift will be charged ₹0 (Free). Add slabs below to charge customers on stairs.',
                      style: TextStyle(fontSize: 12, color: Colors.orange),
                    ),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _stairSlabsList.length,
                    itemBuilder: (context, i) {
                      final slab = _stairSlabsList[i];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Row(
                          children: [
                            Text('Floor ${slab['floor']}:  ₹'),
                            const SizedBox(width: 10),
                            SizedBox(
                              width: 100,
                              height: 36,
                              child: TextField(
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  border: OutlineInputBorder(),
                                ),
                                controller:
                                    TextEditingController(
                                        text: '${slab['charge']}',
                                      )
                                      ..selection = TextSelection.fromPosition(
                                        TextPosition(
                                          offset: '${slab['charge']}'.length,
                                        ),
                                      ),
                                onChanged: (val) {
                                  _stairSlabsList[i]['charge'] =
                                      double.tryParse(val) ?? 0.0;
                                },
                              ),
                            ),
                            const Spacer(),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () {
                                setState(() {
                                  _stairSlabsList.removeAt(i);
                                });
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Add Floor Charge Slab'),
                    onPressed: () {
                      setState(() {
                        final nextFloor = _stairSlabsList.length + 1;
                        _stairSlabsList.add({
                          'floor': nextFloor,
                          'charge': 5.0,
                        });
                      });
                    },
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),

            // ── Shop Banner ──────────────────────────────────────────────────
            _SectionCard(
              icon: Icons.image_outlined,
              iconColor: const Color(0xFF8B5CF6),
              iconBg: const Color(0xFFF3E8FF),
              title: 'Shop Banner',
              subtitle:
                  'This image will be shown to customers when they browse shops.',
              children: [
                GestureDetector(
                  onTap: _isUploading ? null : _pickAndUploadBanner,
                  child: DottedBorder(
                    color: _bannerUrl != null
                        ? Colors.transparent
                        : Colors.grey.shade300,
                    strokeWidth: 1.5,
                    dashPattern: const [6, 4],
                    borderType: BorderType.RRect,
                    radius: const Radius.circular(16),
                    child: ClipRRect(
                      borderRadius: AppRadius.xl2Br,
                      child: AspectRatio(
                        aspectRatio: 16 / 9,
                        child: _bannerUrl != null && _bannerUrl!.isNotEmpty
                            ? Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.network(
                                    _bannerUrl!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const ColoredBox(
                                      color: Color(0xFFF1F5F9),
                                    ),
                                  ),
                                  Positioned(
                                    bottom: 8,
                                    right: 8,
                                    child: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.black54,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(
                                        Icons.edit_outlined,
                                        color: Colors.white,
                                        size: 16,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : Container(
                                color: const Color(0xFFF8FAFC),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(
                                              alpha: 0.06,
                                            ),
                                            blurRadius: 8,
                                          ),
                                        ],
                                      ),
                                      child: _isUploading
                                          ? const Padding(
                                              padding: EdgeInsets.all(12),
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : const Icon(
                                              Icons.upload_outlined,
                                              color: Colors.grey,
                                            ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      _isUploading
                                          ? 'Uploading...'
                                          : 'Upload Cover',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: Colors.grey,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'Tap to choose from gallery',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
                if (_bannerUrl != null && _bannerUrl!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => setState(() => _bannerUrl = null),
                    icon: const Icon(
                      Icons.close,
                      size: 14,
                      color: AppColors.error,
                    ),
                    label: const Text(
                      'Remove Image',
                      style: TextStyle(
                        color: AppColors.error,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFFFCDD2)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      minimumSize: const Size(double.infinity, 36),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),

            // ── Store Location ───────────────────────────────────────────────
            _SectionCard(
              icon: Icons.location_on_outlined,
              iconColor: AppColors.primaryMid,
              iconBg: AppColors.primaryLight,
              title: 'Store Location',
              children: [
                _buildField(
                  'Full Address',
                  _addressController,
                  maxLines: 3,
                  hint: 'Street, Area...',
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _buildField(
                        'City',
                        _cityController,
                        readOnly: false,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildField(
                        'Pincode',
                        _pincodeController,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'Store Location (GPS)',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed:
                            (profileState.isLoading ||
                                profileState.isUpdating ||
                                _isFetchingLocation)
                            ? null
                            : () async {
                                setState(() => _isFetchingLocation = true);
                                try {
                                  await profileNotifier.fetchCurrentLocation();
                                  if (mounted) {
                                    final currentState = ref.read(
                                      profileControllerProvider,
                                    );
                                    if (currentState.error == null) {
                                      if (currentState.address != null) {
                                        _addressController.text =
                                            currentState.address!;
                                      }
                                      if (currentState.city != null) {
                                        _cityController.text =
                                            currentState.city!;
                                      }
                                      if (currentState.pincode != null) {
                                        _pincodeController.text =
                                            currentState.pincode!;
                                      }
                                    }
                                  }
                                } finally {
                                  if (mounted) {
                                    setState(() => _isFetchingLocation = false);
                                  }
                                }
                              },
                        icon: _isFetchingLocation
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    AppColors.primaryMid,
                                  ),
                                ),
                              )
                            : const Icon(
                                Icons.my_location_rounded,
                                size: 16,
                                color: AppColors.primaryMid,
                              ),
                        label: Text(
                          _isFetchingLocation
                              ? 'Fetching Location...'
                              : (profileState.location != null
                                    ? 'Location Captured ✓'
                                    : 'Get Current Location'),
                          style: const TextStyle(
                            color: AppColors.primaryMid,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFFBFDBFE)),
                          backgroundColor: AppColors.primaryLight,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          minimumSize: const Size(0, 40),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── Delivery Time Slots ──────────────────────────────────────────
            _SectionCard(
              icon: Icons.access_time_rounded,
              iconColor: AppColors.primaryMid,
              iconBg: AppColors.primaryLight,
              title: 'Delivery Time Slots',
              subtitle:
                  'Define the time windows when you can fulfill deliveries. Customers pick one during checkout.',
              children: [
                // Active slots
                if (profileState.deliverySlots.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Please add at least one slot for customers to order.',
                      style: TextStyle(
                        color: AppColors.primaryMid,
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: profileState.deliverySlots
                        .map(
                          (slot) => _ActiveSlotChip(
                            label: slot,
                            onDelete: profileState.isUpdating
                                ? () {}
                                : () => profileNotifier.removeSlot(slot),
                          ),
                        )
                        .toList(),
                  ),
                const SizedBox(height: 20),
                const Divider(height: 1),
                const SizedBox(height: 16),
                // Quick add + Custom slot
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'QUICK ADD DEFAULTS',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: _defaultSlots
                                .where(
                                  (s) =>
                                      !profileState.deliverySlots.contains(s),
                                )
                                .map(
                                  (slot) => GestureDetector(
                                    onTap: profileState.isUpdating
                                        ? null
                                        : () => profileNotifier.addSlot(slot),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF8FAFC),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: Colors.grey.shade200,
                                        ),
                                      ),
                                      child: Text(
                                        '+ $slot',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF475569),
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 140,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'CUSTOM SLOT',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _customSlotController,
                                  readOnly: true,
                                  enabled: !profileState.isUpdating,
                                  onTap: profileState.isUpdating
                                      ? null
                                      : _pickCustomSlot,
                                  style: const TextStyle(fontSize: 12),
                                  decoration: InputDecoration(
                                    hintText: 'Tap to select time',
                                    hintStyle: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey,
                                    ),
                                    filled: true,
                                    fillColor: const Color(0xFFF8FAFC),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 8,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              GestureDetector(
                                onTap: profileState.isUpdating
                                    ? null
                                    : () {
                                        final text = _customSlotController.text
                                            .trim();
                                        if (text.isNotEmpty) {
                                          profileNotifier.addSlot(text);
                                          _customSlotController.clear();
                                        }
                                      },
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: profileState.isUpdating
                                        ? Colors.grey
                                        : AppColors.primary,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.add,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),

            // ── Delivery Charges (permission-gated) ─────────────────────────
            if (profileState.hasDeliveryPermission) ...[
              const SizedBox(height: 16),
              _SectionCard(
                icon: Icons.local_shipping_outlined,
                iconColor: AppColors.primaryMid,
                iconBg: AppColors.primaryLight,
                title: 'My Delivery Charges',
                subtitle:
                    'Set your own distance-based pricing. You keep the delivery income.',
                children: [
                  // Max KM row
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFBFDBFE)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'MAXIMUM DELIVERY DISTANCE',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primaryMid,
                                  letterSpacing: 0.4,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Orders beyond this distance will not be accepted.',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Row(
                          children: [
                            SizedBox(
                              width: 60,
                              child: TextField(
                                controller: _maxKmController,
                                keyboardType: TextInputType.number,
                                enabled: !_savingDelivery,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: Colors.white,
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                    horizontal: 8,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: const BorderSide(
                                      color: Color(0xFFBFDBFE),
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: const BorderSide(
                                      color: Color(0xFFBFDBFE),
                                    ),
                                  ),
                                ),
                                onChanged: (v) {
                                  final parsed = int.tryParse(v);
                                  if (parsed != null) {
                                    setState(() => _localMaxKm = parsed);
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              'km',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryMid,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Slab list
                  if (_localSlabs.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFBFDBFE)),
                      ),
                      child: const Text(
                        'No delivery slabs set. Add a slab below.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey,
                        ),
                      ),
                    )
                  else
                    ...List.generate(_localSlabs.length, (i) {
                      final slab = _localSlabs[i];
                      final isPreset = profileState.availableSlabOptions.any(
                        (o) =>
                            o['minKm'] == slab['minKm'] &&
                            o['maxKm'] == slab['maxKm'],
                      );
                      return _buildSlabEditor(
                        i,
                        slab,
                        isPreset,
                        profileState.availableSlabOptions,
                      );
                    }),

                  const SizedBox(height: 12),

                  // Add slab button
                  DottedBorder(
                    color: AppColors.primaryMid,
                    strokeWidth: 1.5,
                    dashPattern: const [5, 4],
                    borderType: BorderType.RRect,
                    radius: const Radius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: _savingDelivery
                          ? null
                          : () {
                              final last = _localSlabs.isNotEmpty
                                  ? _localSlabs.last
                                  : null;
                              final nextMin =
                                  (last?['maxKm'] as num?)?.toInt() ?? 0;
                              setState(() {
                                _localSlabs.add({
                                  'minKm': nextMin,
                                  'maxKm': nextMin + 5,
                                  'charge': 0,
                                });
                              });
                            },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add, size: 16, color: AppColors.primaryMid),
                            SizedBox(width: 6),
                            Text(
                              'Add Another Slab',
                              style: TextStyle(
                                color: AppColors.primaryMid,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Save delivery charges button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _savingDelivery ? null : _handleSaveDelivery,
                      icon: _savingDelivery
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.save_outlined, size: 18),
                      label: Text(
                        _savingDelivery
                            ? 'Saving...'
                            : 'Save My Delivery Charges',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryMid,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSlabEditor(
    int index,
    Map<String, dynamic> slab,
    bool isPreset,
    List<Map<String, dynamic>> options,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primaryLight.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Distance Slab',
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.grey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    DropdownButtonFormField<String>(
                      isDense: true,
                      isExpanded: true,
                      initialValue: isPreset
                          ? '${slab['minKm']}-${slab['maxKm']}'
                          : 'custom',
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: Color(0xFFBFDBFE),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: Color(0xFFBFDBFE),
                          ),
                        ),
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                      items: [
                        ...options.map(
                          (o) => DropdownMenuItem(
                            value: '${o['minKm']}-${o['maxKm']}',
                            child: Text(
                              '${o['minKm']} to ${o['maxKm']} km',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                        const DropdownMenuItem(
                          value: 'custom',
                          child: Text(
                            'Custom...',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                      onChanged: _savingDelivery
                          ? null
                          : (val) {
                              if (val != null && val != 'custom') {
                                final parts = val
                                    .split('-')
                                    .map(num.parse)
                                    .toList();
                                setState(() {
                                  _localSlabs[index] = {
                                    ...slab,
                                    'minKm': parts[0].toInt(),
                                    'maxKm': parts[1].toInt(),
                                  };
                                });
                              }
                            },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'My Charge (₹)',
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.grey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    TextField(
                      keyboardType: TextInputType.number,
                      enabled: !_savingDelivery,
                      controller:
                          TextEditingController(text: '${slab['charge']}')
                            ..selection = TextSelection.collapsed(
                              offset: '${slab['charge']}'.length,
                            ),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: Color(0xFFBFDBFE),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: Color(0xFFBFDBFE),
                          ),
                        ),
                        hintText: 'e.g. 50',
                      ),
                      onChanged: (v) {
                        final charge = double.tryParse(v) ?? 0;
                        _localSlabs[index] = {...slab, 'charge': charge};
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                icon: const Icon(
                  Icons.delete_outline,
                  color: AppColors.error,
                  size: 20,
                ),
                onPressed: _savingDelivery
                    ? null
                    : () => setState(() => _localSlabs.removeAt(index)),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          if (!isPreset) ...[
            const SizedBox(height: 10),
            const Divider(height: 1, color: Color(0xFFBFDBFE)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'From (km)',
                        style: TextStyle(fontSize: 10, color: Colors.grey),
                      ),
                      const SizedBox(height: 4),
                      TextField(
                        keyboardType: TextInputType.number,
                        enabled: !_savingDelivery,
                        controller: TextEditingController(
                          text: '${slab['minKm']}',
                        ),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                        decoration: _slabInputDecoration(),
                        onChanged: (v) {
                          final val = double.tryParse(v) ?? 0;
                          setState(
                            () => _localSlabs[index] = {...slab, 'minKm': val},
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'To (km)',
                        style: TextStyle(fontSize: 10, color: Colors.grey),
                      ),
                      const SizedBox(height: 4),
                      TextField(
                        keyboardType: TextInputType.number,
                        enabled: !_savingDelivery,
                        controller: TextEditingController(
                          text: '${slab['maxKm']}',
                        ),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                        decoration: _slabInputDecoration(),
                        onChanged: (v) {
                          final val = double.tryParse(v) ?? 0;
                          setState(
                            () => _localSlabs[index] = {...slab, 'maxKm': val},
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  InputDecoration _slabInputDecoration() => InputDecoration(
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Color(0xFFBFDBFE)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Color(0xFFBFDBFE)),
    ),
  );

  Widget _buildField(
    String label,
    TextEditingController controller, {
    bool readOnly = false,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? hint,
    int? maxLength,
    Widget? prefixIcon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 5),
        TextField(
          controller: controller,
          readOnly: readOnly,
          enabled: !ref.watch(profileControllerProvider).isUpdating,
          keyboardType: keyboardType,
          maxLines: maxLines,
          maxLength: maxLength,
          style: TextStyle(
            fontSize: 13,
            color: readOnly ? Colors.grey.shade600 : Colors.black87,
          ),
          decoration: InputDecoration(
            counterText: '',
            hintText: hint,
            hintStyle: const TextStyle(fontSize: 12, color: Colors.grey),
            prefixIcon: prefixIcon,
            filled: true,
            fillColor: readOnly
                ? const Color(0xFFF1F5F9)
                : const Color(0xFFF8FAFC),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                color: readOnly
                    ? Colors.transparent
                    : AppColors.primary.withValues(alpha: 0.4),
              ),
            ),
            contentPadding: EdgeInsets.symmetric(
              horizontal: prefixIcon != null ? 0 : 12,
              vertical: 10,
            ),
          ),
        ),
      ],
    );
  }
}

// ── Shared widgets ───────────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String? subtitle;
  final List<Widget> children;

  const _SectionCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    this.subtitle,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 18),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(
              subtitle!,
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ],
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }
}

class _ActiveSlotChip extends StatelessWidget {
  final String label;
  final VoidCallback onDelete;

  const _ActiveSlotChip({required this.label, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 12, right: 6, top: 6, bottom: 6),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onDelete,
            child: Icon(
              Icons.close,
              size: 14,
              color: AppColors.primary.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }
}

// ── DottedBorder ─────────────────────────────────────────────────────────────

class DottedBorder extends StatelessWidget {
  final Widget child;
  final Color color;
  final double strokeWidth;
  final List<double> dashPattern;
  final BorderType borderType;
  final Radius radius;

  const DottedBorder({
    super.key,
    required this.child,
    this.color = Colors.black,
    this.strokeWidth = 1,
    this.dashPattern = const [3, 1],
    this.borderType = BorderType.Rect,
    this.radius = Radius.zero,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DottedBorderPainter(
        color: color,
        strokeWidth: strokeWidth,
        dashPattern: dashPattern,
        borderType: borderType,
        radius: radius,
      ),
      child: child,
    );
  }
}

enum BorderType { Rect, RRect, Circle, Oval }

class _DottedBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final List<double> dashPattern;
  final BorderType borderType;
  final Radius radius;

  _DottedBorderPainter({
    required this.color,
    required this.strokeWidth,
    required this.dashPattern,
    required this.borderType,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;
    final path = Path();
    if (borderType == BorderType.RRect) {
      path.addRRect(RRect.fromLTRBR(0, 0, size.width, size.height, radius));
    } else {
      path.addRect(Rect.fromLTRB(0, 0, size.width, size.height));
    }
    final dashPath = Path();
    double distance = 0;
    for (final double dash in dashPattern) {
      for (final PathMetric metric in path.computeMetrics()) {
        while (distance < metric.length) {
          dashPath.addPath(
            metric.extractPath(distance, distance + dash),
            Offset.zero,
          );
          distance += dash * 2;
        }
      }
    }
    canvas.drawPath(dashPath, paint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
