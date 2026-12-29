part of 'search_tutor_screen.dart';

abstract class _SearchTutorScreenBase extends State<SearchTutorScreen> {
  final _formKey = GlobalKey<FormState>();

  // Text controllers
  final localityCtrl = TextEditingController();

  final _zipcodeCtrl = TextEditingController();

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

  static const _modes = <String>['Online', 'Offline', 'Any'];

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

  @override
  void initState() {
    super.initState();

    _loadUserMeta();
    _getCurrentLocation(quiet: true);
  }

  // -------------------- Location Logic --------------------
  bool _locating = false;

  /// Fills the address from the phone's position. [quiet] is for doing it
  /// unasked: nothing is announced and nothing already filled in is replaced.
  Future<void> _getCurrentLocation({bool quiet = false}) async {
    if (!quiet) setState(() => _locating = true);
    final place = await findCurrentPlace(quiet: quiet);
    if (!mounted) return;
    setState(() {
      _locating = false;
      if (place == null) return;
      if (!quiet || (_latitude ?? '').isEmpty) {
        _latitude = place.latitude;
        _longitude = place.longitude;
      }
      if (place.pincode.isNotEmpty &&
          (!quiet || _zipcodeCtrl.text.trim().isEmpty)) {
        _zipcodeCtrl.text = place.pincode;
      }
    });
  }

  @override
  void dispose() {
    localityCtrl.dispose();
    _zipcodeCtrl.dispose();
    super.dispose();
  }

  void _toast(String msg, {bool isError = false}) =>
      notify(isError ? 'Error' : 'Success', msg);

  Future<void> _onGetOtp() async {
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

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
        placeId: _placeId ?? '');

    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      final msg = await _leadCreate.createOrUpdateLead(req);
      _toast(msg.isNotEmpty ? msg : 'Request sent');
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
}
