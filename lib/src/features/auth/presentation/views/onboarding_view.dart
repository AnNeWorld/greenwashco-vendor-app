
import 'package:flutter/material.dart';
import 'package:greenwashco_vendor/core/constants/app_colors.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:image_picker/image_picker.dart';
import '../controllers/auth_controller.dart';

class OnboardingView extends ConsumerStatefulWidget {
  const OnboardingView({super.key});

  @override
  ConsumerState<OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends ConsumerState<OnboardingView> {
  int _step = 0;

  // Step 1
  final _ownerName = TextEditingController();
  final _whatsapp = TextEditingController();
  final _altContact = TextEditingController();

  // Step 2
  final _storeName = TextEditingController();
  final _displayName = TextEditingController();
  final _addressLine1 = TextEditingController();
  final _area = TextEditingController();
  String? _selectedState;
  String? _selectedCity;
  final _pincode = TextEditingController();
  final _landmark = TextEditingController();
  bool _fetchingLocation = false;

  // Step 3
  final _years = TextEditingController();
  final _volume = TextEditingController();
  final _gst = TextEditingController();
  final _fssai = TextEditingController();
  XFile? _bizLicense;
  XFile? _gstCert;
  bool _agreed = false;

  static const _stepLabels = [
    'Owner Details',
    'Store Details',
    'Business & Legal',
  ];

  // Indian states → major cities
  static const Map<String, List<String>> _stateCities = {
    'Andhra Pradesh': [
      'Visakhapatnam',
      'Vijayawada',
      'Guntur',
      'Nellore',
      'Kurnool',
      'Kakinada',
      'Tirupati',
    ],
    'Arunachal Pradesh': ['Itanagar', 'Naharlagun', 'Pasighat'],
    'Assam': [
      'Guwahati',
      'Silchar',
      'Dibrugarh',
      'Jorhat',
      'Nagaon',
      'Tinsukia',
    ],
    'Bihar': [
      'Patna',
      'Gaya',
      'Bhagalpur',
      'Muzaffarpur',
      'Purnia',
      'Darbhanga',
    ],
    'Chhattisgarh': ['Raipur', 'Bhilai', 'Bilaspur', 'Korba', 'Raigarh'],
    'Goa': ['Panaji', 'Margao', 'Vasco da Gama', 'Mapusa', 'Ponda'],
    'Gujarat': [
      'Ahmedabad',
      'Surat',
      'Vadodara',
      'Rajkot',
      'Bhavnagar',
      'Jamnagar',
      'Gandhinagar',
    ],
    'Haryana': [
      'Faridabad',
      'Gurgaon',
      'Panipat',
      'Ambala',
      'Yamunanagar',
      'Rohtak',
      'Hisar',
    ],
    'Himachal Pradesh': ['Shimla', 'Manali', 'Dharamshala', 'Solan', 'Mandi'],
    'Jharkhand': ['Ranchi', 'Jamshedpur', 'Dhanbad', 'Bokaro', 'Deoghar'],
    'Karnataka': [
      'Bengaluru',
      'Mysuru',
      'Hubballi',
      'Mangaluru',
      'Belagavi',
      'Kalaburagi',
      'Davangere',
    ],
    'Kerala': [
      'Thiruvananthapuram',
      'Kochi',
      'Kozhikode',
      'Thrissur',
      'Kollam',
      'Kannur',
      'Palakkad',
    ],
    'Madhya Pradesh': [
      'Indore',
      'Bhopal',
      'Jabalpur',
      'Gwalior',
      'Ujjain',
      'Sagar',
      'Ratlam',
    ],
    'Maharashtra': [
      'Mumbai',
      'Pune',
      'Nagpur',
      'Thane',
      'Nashik',
      'Aurangabad',
      'Solapur',
      'Navi Mumbai',
      'Kolhapur',
    ],
    'Manipur': ['Imphal', 'Thoubal', 'Bishnupur'],
    'Meghalaya': ['Shillong', 'Tura', 'Jowai'],
    'Mizoram': ['Aizawl', 'Lunglei', 'Champhai'],
    'Nagaland': ['Kohima', 'Dimapur', 'Mokokchung'],
    'Odisha': [
      'Bhubaneswar',
      'Cuttack',
      'Rourkela',
      'Berhampur',
      'Sambalpur',
      'Puri',
    ],
    'Punjab': [
      'Ludhiana',
      'Amritsar',
      'Jalandhar',
      'Patiala',
      'Bathinda',
      'Mohali',
    ],
    'Rajasthan': [
      'Jaipur',
      'Jodhpur',
      'Kota',
      'Bikaner',
      'Ajmer',
      'Udaipur',
      'Alwar',
    ],
    'Sikkim': ['Gangtok', 'Namchi', 'Gyalshing'],
    'Tamil Nadu': [
      'Chennai',
      'Coimbatore',
      'Madurai',
      'Tiruchirappalli',
      'Salem',
      'Tirunelveli',
      'Vellore',
    ],
    'Telangana': [
      'Hyderabad',
      'Warangal',
      'Nizamabad',
      'Karimnagar',
      'Khammam',
      'Ramagundam',
    ],
    'Tripura': ['Agartala', 'Udaipur', 'Dharmanagar'],
    'Uttar Pradesh': [
      'Lucknow',
      'Kanpur',
      'Agra',
      'Varanasi',
      'Meerut',
      'Allahabad',
      'Bareilly',
      'Aligarh',
      'Moradabad',
      'Gorakhpur',
      'Noida',
      'Ghaziabad',
    ],
    'Uttarakhand': [
      'Dehradun',
      'Haridwar',
      'Rishikesh',
      'Nainital',
      'Mussoorie',
      'Roorkee',
    ],
    'West Bengal': [
      'Kolkata',
      'Asansol',
      'Siliguri',
      'Durgapur',
      'Bardhaman',
      'Malda',
      'Howrah',
    ],
    'Delhi': ['New Delhi', 'Delhi', 'Dwarka', 'Rohini'],
    'Jammu & Kashmir': ['Srinagar', 'Jammu', 'Anantnag', 'Baramulla'],
    'Ladakh': ['Leh', 'Kargil'],
    'Puducherry': ['Puducherry', 'Karaikal', 'Mahe'],
    'Chandigarh': ['Chandigarh'],
    'Andaman & Nicobar Islands': ['Port Blair'],
  };

  @override
  void dispose() {
    _ownerName.dispose();
    _whatsapp.dispose();
    _altContact.dispose();
    _storeName.dispose();
    _displayName.dispose();
    _addressLine1.dispose();
    _area.dispose();
    _pincode.dispose();
    _landmark.dispose();
    _years.dispose();
    _volume.dispose();
    _gst.dispose();
    _fssai.dispose();
    super.dispose();
  }

  // ── Validation ───────────────────────────────────────────────────────────────

  String? _validateStep1() {
    if (_ownerName.text.trim().isEmpty) return 'Owner Full Name is required';
    if (_whatsapp.text.trim().length != 10) {
      return 'Enter a valid 10-digit WhatsApp number';
    }
    if (_altContact.text.trim().isNotEmpty &&
        _altContact.text.trim().length != 10) {
      return 'Alternate contact must be 10 digits';
    }
    return null;
  }

  String? _validateStep2() {
    if (_storeName.text.trim().isEmpty) return 'Store Name is required';
    if (_addressLine1.text.trim().isEmpty) return 'Address Line 1 is required';
    if (_area.text.trim().isEmpty) return 'Area / Locality is required';
    if (_selectedState == null) return 'Please select a State';
    if (_selectedCity == null) return 'Please select a City';
    if (_pincode.text.trim().length != 6) {
      return 'Enter a valid 6-digit pincode';
    }
    return null;
  }

  // ── Navigation ───────────────────────────────────────────────────────────────

  void _next() {
    FocusScope.of(context).unfocus();
    final err = _step == 0
        ? _validateStep1()
        : _step == 1
        ? _validateStep2()
        : null;
    if (err != null) {
      _showSnack(err);
      return;
    }
    if (_step < 2) setState(() => _step++);
  }

  void _back() {
    FocusScope.of(context).unfocus();
    if (_step > 0) setState(() => _step--);
  }

  // ── Location ─────────────────────────────────────────────────────────────────

  Future<void> _useCurrentLocation() async {
    setState(() => _fetchingLocation = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _showSnack('Location permission denied');
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      final marks = await placemarkFromCoordinates(pos.latitude, pos.longitude);
      if (marks.isNotEmpty) {
        final p = marks.first;
        setState(() {
          _area.text = p.subLocality?.isNotEmpty == true
              ? p.subLocality!
              : (p.locality ?? '');
          _pincode.text = p.postalCode ?? '';
          final raw = p.administrativeArea ?? '';
          _selectedState = _stateCities.keys.cast<String?>().firstWhere(
            (s) =>
                s!.toLowerCase().contains(raw.toLowerCase()) ||
                raw.toLowerCase().contains(s.toLowerCase()),
            orElse: () => null,
          );
          _selectedCity = null;
          if (_selectedState != null) {
            final cityRaw = p.locality ?? '';
            final cities = _stateCities[_selectedState] ?? [];
            _selectedCity = cities.cast<String?>().firstWhere(
              (c) =>
                  c!.toLowerCase().contains(cityRaw.toLowerCase()) ||
                  cityRaw.toLowerCase().contains(c.toLowerCase()),
              orElse: () => null,
            );
          }
        });
      }
    } catch (_) {
      _showSnack('Could not get location');
    } finally {
      if (mounted) setState(() => _fetchingLocation = false);
    }
  }

  // ── File picker ───────────────────────────────────────────────────────────────

  Future<void> _pickFile({required bool isBizLicense}) async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (file != null && mounted) {
      setState(() => isBizLicense ? _bizLicense = file : _gstCert = file);
    }
  }

  // ── Submit ────────────────────────────────────────────────────────────────────

  Future<void> _submit() async {
    if (!_agreed) {
      _showSnack('Please agree to Difwa Partner Terms & Supply Policies');
      return;
    }
    final userId = ref.read(authControllerProvider).user?.id ?? '';
    final success = await ref
        .read(authControllerProvider.notifier)
        .onboard(
          userId: userId,
          whatsappNumber: '+91${_whatsapp.text.trim()}',
          alternateContact: _altContact.text.trim().isNotEmpty
              ? '+91${_altContact.text.trim()}'
              : null,
          businessDetails: {
            'ownerName': _ownerName.text.trim(),
            'businessName': _storeName.text.trim(),
            if (_displayName.text.trim().isNotEmpty)
              'displayName': _displayName.text.trim(),
            'businessType': 'water_retailer',
            'location': {
              'addressLine1': _addressLine1.text.trim(),
              'area': _area.text.trim(),
              'state': _selectedState,
              'city': _selectedCity,
              'pincode': _pincode.text.trim(),
              if (_landmark.text.trim().isNotEmpty)
                'landmark': _landmark.text.trim(),
            },
            'legal': {
              if (_gst.text.trim().isNotEmpty) 'gst': _gst.text.trim(),
              if (_fssai.text.trim().isNotEmpty) 'fssai': _fssai.text.trim(),
            },
            if (_years.text.trim().isNotEmpty)
              'yearsInBusiness': _years.text.trim(),
            if (_volume.text.trim().isNotEmpty)
              'monthlyPurchaseVolume': _volume.text.trim(),
          },
          businessLicensePath: _bizLicense?.path,
          gstCertPath: _gstCert?.path,
        );

    if (mounted) {
      if (success) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext context) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              backgroundColor: Colors.white,
              title: const Row(
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    color: Colors.green,
                    size: 28,
                  ),
                  SizedBox(width: 10),
                  Text(
                    'Application Submitted',
                    style: TextStyle(
                      color: Color(0xFF0F172A),
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
              content: const Text(
                'Submitted application successfully. Please wait for access share via mail.',
                style: TextStyle(
                  color: Color(0xFF475569),
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop(); // Dismiss dialog
                    ref.read(authControllerProvider.notifier).logout();
                    if (Navigator.of(context).canPop()) {
                      Navigator.of(context).pop();
                    }
                  },
                  child: const Text(
                    'Go to Login',
                    style: TextStyle(
                      color: Color(0xFF2563EB),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      } else {
        final s = ref.read(authControllerProvider);
        final errorMsg = s.error ?? 'Unknown error occurred.';
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              backgroundColor: Colors.white,
              title: const Row(
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    color: Colors.redAccent,
                    size: 28,
                  ),
                  SizedBox(width: 10),
                  Text(
                    'Submission Failed',
                    style: TextStyle(
                      color: Color(0xFF0F172A),
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Failed to submit application.',
                    style: TextStyle(
                      color: Color(0xFF0F172A),
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    errorMsg,
                    style: const TextStyle(
                      color: Color(0xFFE11D48),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Please try again.',
                    style: TextStyle(color: Color(0xFF475569), fontSize: 13),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text(
                    'Try Again',
                    style: TextStyle(
                      color: Color(0xFF2563EB),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      }
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isLoading =
        ref.watch(authControllerProvider).status == AuthStatus.loading;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            // Thin top bar showing overall progress
            Row(
              children: List.generate(
                3,
                (i) => Expanded(
                  child: Container(
                    height: 3,
                    margin: EdgeInsets.only(left: i == 0 ? 0 : 2),
                    color: i <= _step
                        ? const Color(0xFF2563EB)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: KeyedSubtree(
                    key: ValueKey(_step),
                    child: _step == 0
                        ? _buildStep1()
                        : _step == 1
                        ? _buildStep2()
                        : _buildStep3(),
                  ),
                ),
              ),
            ),
            _buildNavBar(isLoading),
          ],
        ),
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────────

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
      child: Row(
        children: [
          Image.asset('assets/images/app_logo.png', height: 26),
          const SizedBox(width: 8),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Difwa',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              Text(
                'Clean Clothes, Greener Planet.',
                style: TextStyle(fontSize: 9, color: Color(0xFF94A3B8)),
              ),
            ],
          ),
          const Spacer(),
          Text(
            '${_stepLabels[_step]} · ${_step + 1}/3',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  // ── Nav bar ───────────────────────────────────────────────────────────────────

  Widget _buildNavBar(bool isLoading) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Row(
        children: [
          if (_step > 0)
            TextButton.icon(
              onPressed: isLoading ? null : _back,
              icon: const Icon(Icons.arrow_back_rounded, size: 16),
              label: const Text(
                'Back',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF64748B),
              ),
            ),
          const Spacer(),
          FilledButton(
            onPressed: isLoading ? null : (_step < 2 ? _next : _submit),
            style: FilledButton.styleFrom(
              backgroundColor: _step == 2 && !_agreed
                  ? const Color(0xFFCBD5E1)
                  : const Color(0xFF2563EB),
              disabledBackgroundColor: const Color(0xFFCBD5E1),
              minimumSize: const Size(140, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _step < 2 ? 'Next' : 'Submit Application',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        _step < 2
                            ? Icons.arrow_forward_rounded
                            : Icons.send_rounded,
                        size: 16,
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  // ── Step heading ──────────────────────────────────────────────────────────────

  Widget _buildStepHeading(String title) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'STEP ${_step + 1} OF 3',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF2563EB),
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 14),
        // Three segment bars
        Row(
          children: List.generate(
            3,
            (i) => Expanded(
              child: Container(
                height: 4,
                margin: EdgeInsets.only(right: i < 2 ? 5 : 0),
                decoration: BoxDecoration(
                  color: i <= _step
                      ? const Color(0xFF2563EB)
                      : const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  // ── Step 1 – Owner Details ────────────────────────────────────────────────────

  Widget _buildStep1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStepHeading('Owner Details'),

        _label('Owner Full Name', req: true),
        _field(
          _ownerName,
          hint: 'Full legal name',
          icon: Icons.person_outline_rounded,
          cap: TextCapitalization.words,
        ),
        _gap(),

        _label('WhatsApp Number', req: true),
        _phoneField(_whatsapp, hint: '10-digit number'),
        _gap(8),

        _label('Alternate Contact'),
        _phoneField(_altContact, hint: 'Optional'),
        const SizedBox(height: 8),
      ],
    );
  }

  // ── Step 2 – Store Details ────────────────────────────────────────────────────

  Widget _buildStep2() {
    final cities = _selectedState != null
        ? (_stateCities[_selectedState] ?? <String>[])
        : <String>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStepHeading('Store Details'),

        _label('Store Name', req: true),
        _field(
          _storeName,
          hint: 'e.g. Gourmet Water',
          icon: Icons.store_outlined,
          cap: TextCapitalization.words,
        ),
        _gap(),

        _label('Display Name'),
        _field(
          _displayName,
          hint: 'Public-facing name (optional)',
          icon: Icons.badge_outlined,
          cap: TextCapitalization.words,
        ),
        _gap(),

        _label('Address Line 1', req: true),
        _field(
          _addressLine1,
          hint: 'Shop no., building, floor, street',
          icon: Icons.home_work_outlined,
        ),
        _gap(),

        // Area / Locality with inline GPS button
        _label('Area / Locality', req: true),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: _field(
                _area,
                hint: 'Locality, suburb, area',
                icon: Icons.map_outlined,
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 48,
              child: OutlinedButton(
                onPressed: _fetchingLocation ? null : _useCurrentLocation,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF2563EB),
                  side: const BorderSide(color: Color(0xFF2563EB)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                child: _fetchingLocation
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF2563EB),
                        ),
                      )
                    : const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.my_location_rounded, size: 15),
                          SizedBox(width: 5),
                          Text(
                            'Use current',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
        _gap(),

        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('State', req: true),
                  const SizedBox(height: 8),
                  _dropdown(
                    value: _selectedState,
                    hint: 'Select state',
                    items: _stateCities.keys.toList(),
                    onChanged: (v) => setState(() {
                      _selectedState = v;
                      _selectedCity = null;
                    }),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('City', req: true),
                  const SizedBox(height: 8),
                  _dropdown(
                    value: _selectedCity,
                    hint: 'Select city',
                    items: cities,
                    onChanged: _selectedState == null
                        ? null
                        : (v) => setState(() => _selectedCity = v),
                  ),
                ],
              ),
            ),
          ],
        ),
        _gap(),

        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('Pincode', req: true),
                  const SizedBox(height: 8),
                  _field(
                    _pincode,
                    hint: '6-digit',
                    icon: Icons.pin_outlined,
                    keyboard: TextInputType.number,
                    maxLen: 6,
                    formatters: [FilteringTextInputFormatter.digitsOnly],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('Landmark'),
                  const SizedBox(height: 8),
                  _field(
                    _landmark,
                    hint: 'Near SBI Bank etc.',
                    icon: Icons.place_outlined,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  // ── Step 3 – Business & Legal ─────────────────────────────────────────────────

  Widget _buildStep3() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStepHeading('Business & Legal'),

        // Optional info banner
        Container(
          margin: const EdgeInsets.only(bottom: 18),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFF0FDF4),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFBBF7D0)),
          ),
          child: const Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 16,
                color: Color(0xFF16A34A),
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'All fields on this page are optional. You can submit without documents.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF15803D),
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),

        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('Years in Business'),
                  const SizedBox(height: 8),
                  _field(
                    _years,
                    hint: 'e.g. 5',
                    icon: Icons.business_center_outlined,
                    keyboard: TextInputType.number,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('Monthly Volume'),
                  const SizedBox(height: 8),
                  _field(
                    _volume,
                    hint: 'e.g. 500 LTR',
                    icon: Icons.local_laundry_service,
                  ),
                ],
              ),
            ),
          ],
        ),
        _gap(),

        _label('GST Number'),
        _field(
          _gst,
          hint: '22AAAAA0000A1Z5',
          icon: Icons.receipt_long_outlined,
          cap: TextCapitalization.characters,
        ),
        _gap(10),

        _label('FSSAI License Number'),
        _field(
          _fssai,
          hint: '14-digit number',
          icon: Icons.verified_outlined,
          keyboard: TextInputType.number,
          maxLen: 14,
          formatters: [FilteringTextInputFormatter.digitsOnly],
        ),
        _gap(),

        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('Business License'),
                  const SizedBox(height: 8),
                  _uploadTile(
                    file: _bizLicense,
                    onTap: () => _pickFile(isBizLicense: true),
                    onRemove: () => setState(() => _bizLicense = null),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('GST Certificate'),
                  const SizedBox(height: 8),
                  _uploadTile(
                    file: _gstCert,
                    onTap: () => _pickFile(isBizLicense: false),
                    onRemove: () => setState(() => _gstCert = null),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Terms checkbox
        GestureDetector(
          onTap: () => setState(() => _agreed = !_agreed),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _agreed
                  ? AppColors.primaryLight
                  : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _agreed
                    ? const Color(0xFF2563EB)
                    : const Color(0xFFE2E8F0),
                width: 1.5,
              ),
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: _agreed ? const Color(0xFF2563EB) : Colors.white,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                      color: _agreed
                          ? const Color(0xFF2563EB)
                          : const Color(0xFFCBD5E1),
                      width: 2,
                    ),
                  ),
                  child: _agreed
                      ? const Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 15,
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'I agree to Difwa Partner Terms & Supply Policies',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'I certify that all information provided is accurate and complete.',
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────────

  Widget _gap([double h = 16]) => SizedBox(height: h);

  Widget _label(String text, {bool req = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF374151),
            ),
          ),
          if (req)
            const Text(
              ' *',
              style: TextStyle(
                color: Color(0xFFEF4444),
                fontWeight: FontWeight.w700,
              ),
            ),
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController ctrl, {
    required String hint,
    required IconData icon,
    TextInputType keyboard = TextInputType.text,
    TextCapitalization cap = TextCapitalization.none,
    int? maxLen,
    List<TextInputFormatter>? formatters,
  }) {
    return TextField(
      controller: ctrl,
      keyboardType: keyboard,
      textCapitalization: cap,
      maxLength: maxLen,
      inputFormatters: formatters,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: Color(0xFF0F172A),
      ),
      decoration: InputDecoration(
        hintText: hint,
        counterText: '',
        prefixIcon: Icon(icon, size: 18, color: const Color(0xFF94A3B8)),
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        contentPadding: const EdgeInsets.symmetric(
          vertical: 13,
          horizontal: 14,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.5),
        ),
        hintStyle: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 13),
      ),
    );
  }

  Widget _phoneField(TextEditingController ctrl, {required String hint}) {
    return TextField(
      controller: ctrl,
      keyboardType: TextInputType.phone,
      maxLength: 10,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: Color(0xFF0F172A),
      ),
      decoration: InputDecoration(
        hintText: hint,
        counterText: '',
        prefixIcon: Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 4, 0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '+91',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(width: 6),
              Container(width: 1, height: 18, color: const Color(0xFFE2E8F0)),
            ],
          ),
        ),
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        contentPadding: const EdgeInsets.symmetric(
          vertical: 13,
          horizontal: 14,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.5),
        ),
        hintStyle: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 13),
      ),
    );
  }

  Widget _dropdown({
    required String? value,
    required String hint,
    required List<String> items,
    required ValueChanged<String?>? onChanged,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      icon: const Icon(
        Icons.keyboard_arrow_down_rounded,
        color: Color(0xFF94A3B8),
        size: 20,
      ),
      hint: Text(
        hint,
        style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 13),
      ),
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: Color(0xFF0F172A),
      ),
      decoration: InputDecoration(
        filled: true,
        fillColor: onChanged == null
            ? const Color(0xFFF1F5F9)
            : const Color(0xFFF8FAFC),
        contentPadding: const EdgeInsets.symmetric(
          vertical: 13,
          horizontal: 14,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.5),
        ),
      ),
      items: items
          .map(
            (s) => DropdownMenuItem(
              value: s,
              child: Text(s, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: onChanged,
    );
  }

  Widget _uploadTile({
    required XFile? file,
    required VoidCallback onTap,
    required VoidCallback onRemove,
  }) {
    if (file != null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFF93C5FD)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.insert_drive_file_outlined,
              color: Color(0xFF2563EB),
              size: 18,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                file.name,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            GestureDetector(
              onTap: onRemove,
              child: const Icon(
                Icons.close_rounded,
                size: 16,
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
      );
    }
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 72,
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(10),
        ),
        child: CustomPaint(
          painter: _DashedBorderPainter(),
          child: const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.upload_rounded, color: Color(0xFF94A3B8), size: 22),
                SizedBox(height: 4),
                Text(
                  'Tap to upload',
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFF94A3B8),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, size.width, size.height),
          const Radius.circular(10),
        ),
      );
    final dashPath = Path();
    for (final metric in path.computeMetrics()) {
      double d = 0;
      while (d < metric.length) {
        dashPath.addPath(metric.extractPath(d, d + 6), Offset.zero);
        d += 10;
      }
    }
    canvas.drawPath(dashPath, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}
