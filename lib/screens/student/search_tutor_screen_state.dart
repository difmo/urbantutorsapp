part of 'search_tutor_screen.dart';

abstract class _SearchTutorScreenBase extends State<SearchTutorScreen> {
  final _formKey = GlobalKey<FormState>();

  // Text controllers
  final nameCtrl = TextEditingController();

  final mobileCtrl = TextEditingController();

  final localityCtrl = TextEditingController();

  final _zipcodeCtrl = TextEditingController();

  final _remarkCtrl = TextEditingController();

  // Selections
  int? boardId;

  int? classId;

  int? subjectId;

  String? modeVal;

  String? _latitude;

  String? _longitude;

  String? _placeId;

  double _fee = 700;

  bool _submitting = false;

  // GetX controllers
  final MasterDataController _md = Get.find<MasterDataController>();

  final LeadMetaController _lead = Get.find<LeadMetaController>();

  final LocationController _loc = Get.find<LocationController>();

  late final CoinsController _c;

  late final ProfileUpdateController _p;

  static const _modes = <String>['Online', 'Offline', 'Any'];

  static const Color blue = Color(0xFF4A90E2);

  final LeadCreateController _leadCreate =
      Get.isRegistered<LeadCreateController>()
          ? Get.find<LeadCreateController>()
          : Get.put(LeadCreateController());

  // --- lead/user meta ---
  String? leadStatus;

  String? userName;

  String? userPhone;

  bool _loadingUserMeta = true;

  bool get hasActiveLead => leadStatus == "1";

  Future<void> _loadUserMeta() async {
    try {
      final s = await StorageService.getUserLeadStatus(); // returns "0"/"1"?
      final n = await StorageService.getUserName();
      final p = await StorageService.getUserPhoneNumber();
      if (!mounted) return;
      setState(() {
        leadStatus = s ?? "0";
        userName = n ?? "";
        userPhone = p ?? "";
        _loadingUserMeta = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        leadStatus = "0";
        userName = "";
        userPhone = "";
        _loadingUserMeta = false;
      });
    }
  }

  // Safe number formatter
  num _toNum(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v;
    return num.tryParse(v.toString()) ?? 0;
  }

  @override
  void initState() {
    super.initState();

    _c = Get.isRegistered<CoinsController>()
        ? Get.find<CoinsController>()
        : Get.put(CoinsController());

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _c.refreshAll();
    });

    _p = Get.isRegistered<ProfileUpdateController>()
        ? Get.find<ProfileUpdateController>()
        : Get.put(ProfileUpdateController());
    _p.fetchProfileForStudent();

    _loadUserMeta();
    _getCurrentLocation();
  }

  // -------------------- Location Logic --------------------
  Future<void> _getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        Get.snackbar('Error', 'Location services are disabled');
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          Get.snackbar('Error', 'Location permission denied');
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        Get.snackbar('Error', 'Location permissions are permanently denied');
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        locationSettings:
            const LocationSettings(accuracy: LocationAccuracy.high),
      );

      // Get address from coordinates with resilient HTTP fallback
      final geo = await GeoHelper.getAddressFromCoordinates(
        position.latitude,
        position.longitude,
      );
      final postalCode = geo?.postalCode;

      if (mounted) {
        setState(() {
          _latitude = position.latitude.toString();
          _longitude = position.longitude.toString();
          if (postalCode != null &&
              postalCode.isNotEmpty &&
              _zipcodeCtrl.text.isEmpty) {
            _zipcodeCtrl.text = postalCode;
          }
        });
        Get.snackbar('Success', 'Location retrieved successfully',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.green.shade100);
      }
    } catch (e) {
      if (!mounted) return;
      Get.snackbar('Error', 'Failed to get location: $e');
    }
  }

  @override
  void dispose() {
    nameCtrl.dispose();
    mobileCtrl.dispose();
    localityCtrl.dispose();
    _zipcodeCtrl.dispose();
    _remarkCtrl.dispose();
    super.dispose();
  }

  bool _isGeneric(String? s) {
    if (s == null) return true;
    final t = s.trim().toLowerCase();
    return t.isEmpty ||
        t == 'user' ||
        t == 'student' ||
        t == 'urban user' ||
        t == 'tutor';
  }

  String _resolveName(String? serverName) {
    final s = (serverName ?? '').trim();
    final cached = StorageService.cachedUserName?.trim() ?? '';
    if (!_isGeneric(s)) return s;
    if (!_isGeneric(cached)) return cached;
    return 'Student';
  }

  String _initial(String? name) {
    final n = _resolveName(name);
    return n.characters.first.toUpperCase();
  }

  String _firstName(String? name) {
    final n = _resolveName(name);
    final parts = n.split(RegExp(r'\s+'));
    return parts.first;
  }

  ThemeData? _themeData;

  SliderThemeData? _sliderThemeData;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _themeData = Theme.of(context);
    _sliderThemeData = SliderTheme.of(context);
  }

  void _toast(String msg, {bool isError = false}) {
    Get.snackbar(
      isError ? 'Notice' : 'Success',
      msg,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: isError ? Colors.redAccent : Colors.green.shade600,
      colorText: Colors.white,
      margin: const EdgeInsets.all(12),
      duration: const Duration(seconds: 3),
    );
  }

  Future<void> _onGetOtp() async {
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    if (!checkForm(_formKey)) return;

    if (boardId == null) return _toast('Please select a Board', isError: true);
    if (classId == null) return _toast('Please select a Class', isError: true);
    if (subjectId == null) {
      return _toast('Please select a Subject', isError: true);
    }

    final subjectValid = _lead.subjects.any((s) => s.subjectId == subjectId);
    if (!subjectValid) {
      return _toast('Selected subject is not valid for the chosen Board/Class',
          isError: true);
    }

    final locText = localityCtrl.text.trim();
    if (locText.isEmpty) {
      return _toast('Please enter your Locality', isError: true);
    }

    if (modeVal == null) {
      return _toast('Please select Teaching Mode', isError: true);
    }

    final userId = await StorageService.getUserId();
    if (!mounted) return;
    if (userId == null) {
      return _toast('User not found. Please login again.', isError: true);
    }
    final req = LeadCreateRequest(
        name: userName ?? "",
        mobile: userPhone ?? "",
        boardId: boardId!.toString(),
        classId: classId!.toString(),
        subjectId: subjectId!.toString(),
        location: locText,
        mode: modeVal ?? '',
        fee: _fee.round().toString(),
        userId: userId,
        tutorGender: 'Any',
        maxHits: "1",
        supportAgent: '',
        leadId: '',
        pincode: _zipcodeCtrl.text.toString(),
        latitude: _latitude ?? '',
        longitude: _longitude ?? '',
        remark: _remarkCtrl.text.trim(),
        placeId: _placeId ?? '');

    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      final msg = await _leadCreate.createOrUpdateLead(req);
      _toast(msg.isNotEmpty ? msg : 'Lead updated successfully');
      await StorageService.saveUserLeadStatus("1");
      if (mounted) {
        setState(() {
          leadStatus = "1";
        });
      }
    } catch (e) {
      final message = (e is ApiException)
          ? e.message
          : e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
      _toast(message, isError: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
}
