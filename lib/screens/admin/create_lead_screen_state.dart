part of 'create_lead_screen.dart';

abstract class _CreateLeadScreenBase extends State<CreateLeadScreen> {
  late final CoinsController _c;

  late final ProfileUpdateController _p;

  bool get _isEditing => widget.lead != null && (widget.edit ?? false);

  bool get _isRepost => widget.lead != null && (widget.repost ?? false);

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  final _zipcodeCtrl = TextEditingController();

  // --- lead/user meta ---
  String? leadStatus;

  String? userName;

  String? userPhone;

  bool get hasActiveLead => leadStatus == "1";

  String? _latitude;

  String? _longitude;

  String? _placeId;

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
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        leadStatus = "0";
        userName = "";
        userPhone = "";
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
    _p.fetchProfileForAdmin();

    _loadUserMeta();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (_md.masterData.value == null) {
        await _md.fetchMasterData();
      }
      await _hydrateFromLeadIfEditing();
    });
    // A lead being edited keeps its own place, not where the phone is now.
    if (widget.lead == null) _getCurrentLocation();
  }

  final _formKey = GlobalKey<FormState>();

  // Controllers (use existing instances if registered)
  final LeadCreateController _leadCreate =
      Get.isRegistered<LeadCreateController>()
          ? Get.find<LeadCreateController>()
          : Get.put(LeadCreateController());

  final MasterDataController _md = Get.isRegistered<MasterDataController>()
      ? Get.find<MasterDataController>()
      : Get.put(MasterDataController());

  final LeadMetaController _lead = Get.isRegistered<LeadMetaController>()
      ? Get.find<LeadMetaController>()
      : Get.put(LeadMetaController());

  final LocationController _loc = Get.isRegistered<LocationController>()
      ? Get.find<LocationController>()
      : Get.put(LocationController());

  // Text fields
  final nameCtrl = TextEditingController();

  final phoneCtrl = TextEditingController();

  final localityCtrl = TextEditingController();

  final timingCtrl = TextEditingController();

  final feeCtrl = TextEditingController();

  final coinsCtrl = TextEditingController();

  final remarksCtrl = TextEditingController();

  // Dropdown values
  int? boardId;

  int? classId;

  int? subjectId;

  String? tutorGender;

  String? maxHits;

  String? teachingMode;

  String? selectedState;

  String? selectedSupportAgent;

  bool _submitting = false;

  // What the lead looked like when it was opened for editing.
  List<Object?>? _original;
  String? _originalMaxHits;

  List<Object?> _serverFields() => [
        nameCtrl.text.trim(),
        phoneCtrl.text.trim(),
        localityCtrl.text.trim(),
        _zipcodeCtrl.text.trim(),
        feeCtrl.text.trim(),
        coinsCtrl.text.trim(),
        remarksCtrl.text.trim(),
        boardId,
        classId,
        subjectId,
        teachingMode,
      ];

  // Lead modes the server accepts (as in the admin panel's lead form).
  static const _modes = <String>['Online', 'Offline', 'Any'];

  static const _maxHitsList = <String>['1', '2', '3'];

  @override
  void dispose() {
    nameCtrl.dispose();
    phoneCtrl.dispose();
    localityCtrl.dispose();
    timingCtrl.dispose();
    feeCtrl.dispose();
    coinsCtrl.dispose();
    remarksCtrl.dispose();
    _zipcodeCtrl.dispose();
    super.dispose();
  }

  // -------------------- Location Logic --------------------
  Future<void> _getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        // Get.snackbar('Error', 'Location services are disabled');
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          // Get.snackbar('Error', 'Location permission denied');
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        // Get.snackbar('Error', 'Location permissions are permanently denied');
        return;
      }

      if (mounted) setState(() {});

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
        // Get.snackbar('Success', 'Location retrieved successfully',
        //     snackPosition: SnackPosition.BOTTOM,
        //     backgroundColor: Colors.green.shade100);
      }
    } catch (e) {
      if (mounted) setState(() {});
      // Get.snackbar('Error', 'Failed to get location: $e');
    }
  }

  Future<void> _hydrateFromLeadIfEditing() async {
    final l = widget.lead;
    if (l == null) return;

    // ---- Simple text fields ----
    nameCtrl.text = l.studentName.trim();
    phoneCtrl.text = l.mobile.toString().trim();
    localityCtrl.text = l.location.trim();
    remarksCtrl.text = l.remark.trim();
    _zipcodeCtrl.text = l.pincode.trim();
    _latitude = l.latitude;
    _longitude = l.longitude;
    _placeId = l.placeId;

    // If your payload distinguishes between "fee" and "coins", map accordingly.
    // Here: price = hourly fee, coins = coins needed (fallbacks covered).
    // The server sends "650.00" but only accepts whole rupees.
    final feeStr = double.tryParse(l.price)?.round().toString() ?? '';
    final coinsStr = (int.tryParse(l.coins) == null)
        ? '300' // sensible default for old leads without coins
        : l.coins.toString().trim();

    feeCtrl.text = feeStr;
    coinsCtrl.text = coinsStr;

    // ---- Selects (mode, state, max hits, gender if you use it) ----
    // Only a value the dropdown offers (old leads may say 'Hybrid').
    final mode = l.mode.trim().toLowerCase();
    teachingMode = mode == 'hybrid'
        ? 'Any'
        : _modes.firstWhereOrNull((m) => m.toLowerCase() == mode);
    selectedState = l.state.trim().isEmpty ? null : l.state.trim();

    // Max hits (lead_count) → your Dropdown needs a string like "1","2","3"
    final leadCountStr = l.leadCount;
    // Left empty when the limit isn't known, rather than claiming it is 1.
    maxHits = _maxHitsList.contains(leadCountStr) ? leadCountStr : null;

    // If you add a Tutor Gender dropdown later:
    // final g = (l.typeOfTeacher ?? l.tutorGender ?? '').trim();
    // tutorGender = g.isEmpty ? null : g;

    setState(() {}); // reflect the simple fields immediately

    // ---- Resolve Board → Class → Subject by NAME, then set their ids ----
    final boards = _md.masterData.value?.data.boardLead ?? [];
    String norm(String? s) => (s ?? '').trim().toLowerCase();

    final boardMatch = boards.firstWhereOrNull(
      (b) => norm(b.boardLabel.toString()) == norm(l.boardName),
    );

    if (boardMatch != null) {
      boardId = boardMatch.boardId;
      setState(() {}); // show the board instantly
      await _lead.loadClasses(boardId!); // load classes for selected board

      final classMatch = _lead.classes.firstWhereOrNull(
        (c) => norm(c.className) == norm(l.courseName),
      );
      if (classMatch != null) {
        classId = classMatch.classId;
        setState(() {});
        await _lead.loadSubjects(classId: classId!, boardId: boardId!);

        final subjectMatch = _lead.subjects.firstWhereOrNull(
          (s) => norm(s.subjectName) == norm(l.subjectName),
        );
        if (subjectMatch != null) {
          subjectId = subjectMatch.subjectId;
        }
      }
    }

    _original = _serverFields();
    _originalMaxHits = maxHits;
    if (mounted) setState(() {}); // final refresh after async loads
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

  Future<void> _submitForm() async {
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

    if (teachingMode == null) {
      return _toast('Please select Teaching Mode', isError: true);
    }
    // if (selectedState == null) return _toast('Please select State');

    final phoneOk = RegExp(r'^\d{10}$').hasMatch(phoneCtrl.text.trim());
    if (!phoneOk) {
      return _toast('Enter a valid 10-digit mobile number', isError: true);
    }

    // The server answers an edit that changes nothing with "Lead Already
    // exists", and it has no field for Max Hits, so don't send those.
    if (_isEditing && listEquals(_original, _serverFields())) {
      final hitsChanged = maxHits != null && maxHits != _originalMaxHits;
      if (hitsChanged) await MaxHitsStore.save(widget.lead!.id, maxHits!);
      _toast(hitsChanged
          ? 'Max Hits saved on this phone'
          : 'There were no changes to save');
      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context, hitsChanged);
      }
      return;
    }

    final userId = await StorageService.getUserId();
    if (userId == null) {
      return _toast('User not found. Please login again.', isError: true);
    }

    final req = LeadCreateRequest(
        name: nameCtrl.text.trim(),
        mobile: phoneCtrl.text.trim(),
        boardId: boardId!.toString(),
        classId: classId!.toString(),
        subjectId: subjectId!.toString(),
        location: locText,
        mode: teachingMode ?? '',
        fee: feeCtrl.text.trim(),
        userId: userId,
        tutorGender: tutorGender ?? 'Any',
        maxHits: maxHits!,
        supportAgent: selectedSupportAgent ?? '',
        leadId: _isEditing && (widget.lead?.id ?? 0) > 0
            ? widget.lead!.id.toString()
            : '',
        pincode: _zipcodeCtrl.text.toString(),
        latitude: _latitude ?? '0.0',
        longitude: _longitude ?? '0.0',
        coins: coinsCtrl.text.trim(),
        remark: remarksCtrl.text.trim(),
        state: selectedState,
        placeId: _placeId ?? '');

    if (_submitting) return;
    setState(() => _submitting = true);

    try {
      final res = await _leadCreate.createOrUpdateLead(req);
      _toast(res.isNotEmpty ? res : 'Lead saved successfully');
      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      final message = (e is ApiException)
          ? e.message
          : e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
      _toast(
          message.toLowerCase().contains('already exists')
              ? 'This lead is already posted. Change a detail, such as the '
                  'fee or remark, to post it again.'
              : message,
          isError: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}
