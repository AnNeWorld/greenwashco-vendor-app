import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:greenwashco_vendor/core/api/api_client.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:greenwashco_vendor/src/features/auth/presentation/controllers/auth_controller.dart';

class ProfileState {
  final bool isLoading;
  final bool isUpdating;
  final List<String> deliverySlots;
  // {slot: "9-10 AM", available: true/false}
  final List<Map<String, dynamic>> slotsAvailability;
  final List<Map<String, dynamic>> deliverySlabs;
  final List<Map<String, dynamic>> availableSlabOptions;
  final int maxDeliveryKm;
  final bool hasDeliveryPermission;
  final Map<String, double>? location;
  final String? address;
  final String? city;
  final String? stateName;
  final String? pincode;
  final String? landmark;
  final String? storeImage;
  final String? businessName;
  final String? storeDisplayName;
  final String? whatsappNumber;
  final String? email;
  final String? error;

  ProfileState({
    this.isLoading = false,
    this.isUpdating = false,
    this.deliverySlots = const [],
    this.slotsAvailability = const [],
    this.deliverySlabs = const [],
    this.availableSlabOptions = const [],
    this.maxDeliveryKm = 30,
    this.hasDeliveryPermission = false,
    this.location,
    this.address,
    this.city,
    this.stateName,
    this.pincode,
    this.landmark,
    this.storeImage,
    this.businessName,
    this.storeDisplayName,
    this.whatsappNumber,
    this.email,
    this.error,
  });

  ProfileState copyWith({
    bool? isLoading,
    bool? isUpdating,
    List<String>? deliverySlots,
    List<Map<String, dynamic>>? slotsAvailability,
    List<Map<String, dynamic>>? deliverySlabs,
    List<Map<String, dynamic>>? availableSlabOptions,
    int? maxDeliveryKm,
    bool? hasDeliveryPermission,
    Map<String, double>? location,
    String? address,
    String? city,
    String? stateName,
    String? pincode,
    String? landmark,
    String? storeImage,
    String? businessName,
    String? storeDisplayName,
    String? whatsappNumber,
    String? email,
    Object? error = _sentinel,
  }) {
    return ProfileState(
      isLoading: isLoading ?? this.isLoading,
      isUpdating: isUpdating ?? this.isUpdating,
      deliverySlots: deliverySlots ?? this.deliverySlots,
      slotsAvailability: slotsAvailability ?? this.slotsAvailability,
      deliverySlabs: deliverySlabs ?? this.deliverySlabs,
      availableSlabOptions: availableSlabOptions ?? this.availableSlabOptions,
      maxDeliveryKm: maxDeliveryKm ?? this.maxDeliveryKm,
      hasDeliveryPermission:
          hasDeliveryPermission ?? this.hasDeliveryPermission,
      location: location ?? this.location,
      address: address ?? this.address,
      city: city ?? this.city,
      stateName: stateName ?? this.stateName,
      pincode: pincode ?? this.pincode,
      landmark: landmark ?? this.landmark,
      storeImage: storeImage ?? this.storeImage,
      businessName: businessName ?? this.businessName,
      storeDisplayName: storeDisplayName ?? this.storeDisplayName,
      whatsappNumber: whatsappNumber ?? this.whatsappNumber,
      email: email ?? this.email,
      error: identical(error, _sentinel) ? this.error : error as String?,
    );
  }

  static const _sentinel = Object();
}

class ProfileController extends Notifier<ProfileState> {
  @override
  ProfileState build() {
    // Fetch profile data after build
    Future.microtask(() => fetchProfile());
    return ProfileState();
  }

  Future<void> fetchProfile() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final apiClient = ref.read(apiClientProvider);
      final user = ref.read(authControllerProvider).user;
      if (user == null) return;

      final response = await apiClient.get('/auth/me/${user.id}');
      final data = response['data'] ?? response;

      final biz = data['businessDetails'] ?? {};
      final loc = biz['location'] ?? {};

      // Parse server-side availability list (new field).
      // Fall back to plain deliverySlots (all available) if the new field is absent.
      final rawAvailability =
          biz['deliverySlotsAvailability'] ??
          data['deliverySlotsAvailability'] ??
          response['deliverySlotsAvailability'];
      final List<Map<String, dynamic>> parsedAvailability =
          rawAvailability is List
          ? List<Map<String, dynamic>>.from(
              rawAvailability.map(
                (s) => <String, dynamic>{
                  'slot': s['slot']?.toString() ?? '',
                  'available': s['available'] ?? true,
                },
              ),
            )
          : List<String>.from(biz['deliverySlots'] ?? [])
                .map((s) => <String, dynamic>{'slot': s, 'available': true})
                .toList();

      state = state.copyWith(
        isLoading: false,
        hasDeliveryPermission: data['deliveryChargePermission'] == true,
        deliverySlots: List<String>.from(biz['deliverySlots'] ?? []),
        slotsAvailability: parsedAvailability,
        address: loc['address'],
        city: loc['city'],
        stateName: loc['state'],
        pincode: loc['pincode'],
        landmark: loc['landmark'],
        storeImage: biz['storeImage']?.toString(),
        businessName: biz['businessName']?.toString(),
        storeDisplayName: biz['storeDisplayName']?.toString(),
        whatsappNumber: (data['whatsappNumber'] ?? biz['whatsappNumber'])
            ?.toString(),
        email: data['email']?.toString(),
        location: loc['coordinates'] != null
            ? {
                'lat': (loc['coordinates']['lat'] as num).toDouble(),
                'lng': (loc['coordinates']['lng'] as num).toDouble(),
              }
            : null,
      );

      // If they have permission, fetch delivery charges too
      if (state.hasDeliveryPermission) {
        await fetchDeliveryCharges();
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> fetchDeliveryCharges() async {
    try {
      final apiClient = ref.read(apiClientProvider);
      final response = await apiClient.get('/retailer/delivery-charges');
      if (response['success'] == true) {
        final data = response['data'];
        state = state.copyWith(
          deliverySlabs: List<Map<String, dynamic>>.from(
            data['retailerDeliverySlabs'] ?? [],
          ),
          availableSlabOptions: List<Map<String, dynamic>>.from(
            data['availableSlabOptions'] ?? [],
          ),
          maxDeliveryKm:
              (data['retailerMaxDeliveryKm'] as num?)?.toInt() ??
              (data['maxDeliveryKm'] as num?)?.toInt() ??
              30,
        );
      }
    } catch (e) {
      print('Error fetching delivery charges: $e');
    }
  }

  Future<void> updateProfile(Map<String, dynamic> data) async {
    state = state.copyWith(isUpdating: true, error: null);
    try {
      final apiClient = ref.read(apiClientProvider);

      // Structure the payload exactly like the web version
      final payload = {
        'businessDetails': {
          'businessName': data['businessName'],
          'storeDisplayName': data['storeDisplayName'],
          'businessType': data['businessType'],
          'storeImage': data['storeImage'],
          'location': {
            'address': data['address'],
            'city': data['city'],
            'state': data['state'],
            'pincode': data['pincode'],
            'landmark': data['landmark'],
            'coordinates': data['coordinates'],
          },
          'deliverySlots': data['deliverySlots'],
        },
        'whatsappNumber': data['whatsappNumber'],
        'email': data['email'],
      };

      await apiClient.put('/retailer/profile', data: payload);
      await fetchProfile();
      state = state.copyWith(isUpdating: false);
    } catch (e) {
      state = state.copyWith(isUpdating: false, error: e.toString());
    }
  }

  Future<void> updateDeliveryCharges(
    List<Map<String, dynamic>> slabs,
    int maxKm,
  ) async {
    state = state.copyWith(isUpdating: true, error: null);
    try {
      final apiClient = ref.read(apiClientProvider);
      final response = await apiClient.post(
        '/retailer/delivery-charges',
        data: {'slabs': slabs, 'retailerMaxDeliveryKm': maxKm},
      );

      if (response['success'] == true) {
        final newData = response['data'];
        state = state.copyWith(
          isUpdating: false,
          deliverySlabs: List<Map<String, dynamic>>.from(newData['slabs']),
          maxDeliveryKm: newData['retailerMaxDeliveryKm'],
        );
      } else {
        state = state.copyWith(
          isUpdating: false,
          error: response['message'] ?? 'Failed to update delivery charges',
        );
      }
    } catch (e) {
      state = state.copyWith(isUpdating: false, error: e.toString());
    }
  }

  /// Fetches live slot availability from the server.
  /// Pass [date] (YYYY-MM-DD) for future-dated subscription checks; omit for today.
  ///
  /// Primary:   GET /shops/:id/slots  (lightweight, preferred when available)
  /// Fallback:  GET /auth/me/:id      (full profile — always returns deliverySlotsAvailability)
  Future<void> fetchSlotAvailability({String? date}) async {
    final user = ref.read(authControllerProvider).user;
    if (user == null) return;
    final apiClient = ref.read(apiClientProvider);

    // ── Primary: lightweight /slots endpoint ─────────────────────────────────
    try {
      final qp = date != null ? {'date': date} : null;
      final response = await apiClient.get(
        '/app/shops/${user.id}/slots',
        queryParameters: qp,
      );
      // API may return data as: { data: [...] }  OR  { slots: [...] }  OR  { deliverySlotsAvailability: [...] }
      final dataField = response['data'];
      final raw =
          response['deliverySlotsAvailability'] ??
          response['slots'] ??
          (dataField is List ? dataField : null) ??
          (dataField is Map ? dataField['deliverySlotsAvailability'] : null) ??
          [];
      if (raw is List && raw.isNotEmpty) {
        final parsed = List<Map<String, dynamic>>.from(
          raw.map(
            (s) => <String, dynamic>{
              'slot': s['slot']?.toString() ?? '',
              'available': s['available'] ?? true,
            },
          ),
        );
        // Filter to only slots that exist in local deliverySlots list
        final localSlots = state.deliverySlots;
        state = state.copyWith(
          slotsAvailability: localSlots.isEmpty
              ? parsed
              : parsed.where((s) => localSlots.contains(s['slot'])).toList(),
        );
        return; // success — no need for fallback
      }
    } catch (_) {
      // /shops/:id/slots not yet live (404) or another transient error —
      // fall through to the profile-based fallback below.
    }

    // ── Fallback: re-fetch full profile to get fresh deliverySlotsAvailability ─
    try {
      final profileResp = await apiClient.get('/auth/me/${user.id}');
      final data = profileResp['data'] ?? profileResp;
      final biz = data['businessDetails'] ?? {};
      final rawAvail =
          biz['deliverySlotsAvailability'] ??
          data['deliverySlotsAvailability'] ??
          profileResp['deliverySlotsAvailability'];

      if (rawAvail is List && rawAvail.isNotEmpty) {
        final parsed = List<Map<String, dynamic>>.from(
          rawAvail.map(
            (s) => <String, dynamic>{
              'slot': s['slot']?.toString() ?? '',
              'available': s['available'] ?? true,
            },
          ),
        );
        final localSlots = state.deliverySlots;
        state = state.copyWith(
          slotsAvailability: localSlots.isEmpty
              ? parsed
              : parsed.where((s) => localSlots.contains(s['slot'])).toList(),
        );
        return;
      }
    } catch (_) {
      // Profile fetch also failed — keep whatever we already have.
    }

    // ── Last resort: mark all known slots as available ────────────────────────
    if (state.slotsAvailability.isEmpty && state.deliverySlots.isNotEmpty) {
      state = state.copyWith(
        slotsAvailability: state.deliverySlots
            .map((s) => <String, dynamic>{'slot': s, 'available': true})
            .toList(),
      );
    }
  }

  void addSlot(String slot) {
    if (slot.isNotEmpty && !state.deliverySlots.contains(slot)) {
      state = state.copyWith(deliverySlots: [...state.deliverySlots, slot]);
    }
  }

  void removeSlot(String slot) {
    state = state.copyWith(
      deliverySlots: state.deliverySlots.where((s) => s != slot).toList(),
      // Also remove from slotsAvailability so the toggle list stays in sync.
      slotsAvailability: state.slotsAvailability
          .where((s) => s['slot'] != slot)
          .toList(),
    );
  }

  /// Toggles a delivery slot's real-time availability via PATCH /retailer/slots.
  /// Uses optimistic update — reverts on error.
  Future<void> updateSlotAvailability(String slot, bool available) async {
    // Optimistic update
    final previousList = state.slotsAvailability;
    state = state.copyWith(
      slotsAvailability: previousList.map((s) {
        if (s['slot'] == slot) {
          return <String, dynamic>{'slot': slot, 'available': available};
        }
        return s;
      }).toList(),
    );

    try {
      final apiClient = ref.read(apiClientProvider);
      final response = await apiClient.patch(
        '/retailer/slots',
        data: {'slot': slot, 'available': available},
      );
      if (response != null && response['success'] == false) {
        throw response['message'] ?? 'Failed to update slot availability';
      }
    } catch (e) {
      // Rollback on failure
      state = state.copyWith(
        slotsAvailability: previousList,
        error: e.toString().replaceFirst('Exception: ', ''),
      );
      // Auto-clear error after 4 s
      Future.delayed(const Duration(seconds: 4), () {
        if (ref.mounted) state = state.copyWith(error: null);
      });
    }
  }

  void addSlab(int min, int max, int charge) {
    state = state.copyWith(
      deliverySlabs: [
        ...state.deliverySlabs,
        {'minKm': min, 'maxKm': max, 'charge': charge},
      ],
    );
  }

  Future<void> removeSlab(int index) {
    final newList = List<Map<String, dynamic>>.from(state.deliverySlabs);
    newList.removeAt(index);
    state = state.copyWith(deliverySlabs: newList);
    return Future.value();
  }

  Future<void> toggleShopStatus() async {
    state = state.copyWith(isUpdating: true, error: null);
    try {
      final apiClient = ref.read(apiClientProvider);
      await apiClient.patch('/retailer/toggle-status');
      await fetchProfile();
      state = state.copyWith(isUpdating: false);
    } catch (e) {
      state = state.copyWith(isUpdating: false, error: e.toString());
    }
  }

  Future<void> fetchCurrentLocation() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) throw 'Location services are disabled.';

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw 'Location permissions are denied';
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw 'Location permissions are permanently denied';
      }

      final position = await Geolocator.getCurrentPosition();

      // Update coordinates immediately
      state = state.copyWith(
        location: {'lat': position.latitude, 'lng': position.longitude},
      );

      // Fetch structured address from backend for parity with web
      final apiClient = ref.read(apiClientProvider);
      final response = await apiClient.get(
        '/retailer/reverse-geocode',
        queryParameters: {'lat': position.latitude, 'lng': position.longitude},
      );

      if (response['success'] == true && response['data'] != null) {
        final d = response['data'];
        state = state.copyWith(
          isLoading: false,
          address: d['address'],
          city: d['city'],
          pincode: d['pincode'],
          stateName: d['state'],
          landmark: d['landmark'],
        );
      } else {
        // Fallback to local geocoding if API fails
        final placemarks = await placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        );
        if (placemarks.isNotEmpty) {
          final p = placemarks.first;
          state = state.copyWith(
            isLoading: false,
            address: '${p.street}, ${p.subLocality}, ${p.locality}',
            city: p.locality,
            pincode: p.postalCode,
            stateName: p.administrativeArea,
          );
        } else {
          state = state.copyWith(isLoading: false);
        }
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }
}

final profileControllerProvider =
    NotifierProvider<ProfileController, ProfileState>(() {
      return ProfileController();
    });
