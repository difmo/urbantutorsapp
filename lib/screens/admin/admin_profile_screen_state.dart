part of 'admin_profile_screen.dart';

abstract class _AdminProfileScreenBase extends State<AdminProfileScreen> {
  // Controllers
  final ProfileUpdateController _p = Get.isRegistered<ProfileUpdateController>()
      ? Get.find<ProfileUpdateController>()
      : Get.put(ProfileUpdateController());

  final MasterDataController _master = Get.isRegistered<MasterDataController>()
      ? Get.find<MasterDataController>()
      : Get.put(MasterDataController());

  final LocationController _loc = Get.isRegistered<LocationController>()
      ? Get.find<LocationController>()
      : Get.put(LocationController());

  late final CoinsController _c;

  // Form state
  final _formKey = GlobalKey<FormState>();

  bool _saving = false;

  bool _locLoading = false;

  // Text fields
  final _fullNameCtrl = TextEditingController();

  final _phoneCtrl = TextEditingController();

  final _emailCtrl = TextEditingController();

  final _agencyNameCtrl = TextEditingController();

  final _bussinessInYearCtrl = TextEditingController();

  final _fbPageLinkCtrl = TextEditingController();

  final _instaLinkCtrl = TextEditingController();

  final _teleLinkCtrl = TextEditingController();

  final _localityCtrl = TextEditingController();

  final _zipcodeCtrl = TextEditingController();

  final _accountHolderNameCtrl = TextEditingController();

  final _bankNameCtrl = TextEditingController();

  final _accountNumberCtrl = TextEditingController();

  final _ifscCodeCtrl = TextEditingController();

  final FocusNode _localityFocusNode = FocusNode();

  // Location data
  String? _latitude;

  String? _longitude;

  String? _placeId;

  String? modeVal;

  String? stateVal;

  // Image pickers
  final ImagePicker _picker = ImagePicker();

  XFile? _profileImage;

  String? _profileImageUrl;

  XFile? _agencyLogo;

  String? _agencyLogoUrl;

  // Misc
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  final List<Worker> _workers = [];

  @override
  void initState() {
    super.initState();

    _c = Get.isRegistered<CoinsController>()
        ? Get.find<CoinsController>()
        : Get.put(CoinsController());
    WidgetsBinding.instance.addPostFrameCallback((_) => _c.refreshAll());

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _hydrate();
      if (_master.masterData.value == null) {
        _master.fetchMasterData();
      }
      await _p.fetchProfileForAdmin();
      await _hydrate();
    });

    // Re-hydrate whenever profile changes
    _workers.add(ever(_p.adminProfileData, (_) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await _hydrate();
      });
    }));
  }

  @override
  void dispose() {
    for (final w in _workers) {
      w.dispose();
    }
    _fullNameCtrl.dispose();
    _agencyNameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _localityCtrl.dispose();
    _localityFocusNode.dispose();
    _zipcodeCtrl.dispose();
    _accountHolderNameCtrl.dispose();
    _bankNameCtrl.dispose();
    _accountNumberCtrl.dispose();
    _ifscCodeCtrl.dispose();
    super.dispose();
  }

  String? _resolveImageUrl(String? path) {
    if (path == null) return null;
    final trimmed = path.trim();
    if (trimmed.isEmpty ||
        trimmed.toLowerCase() == 'null' ||
        trimmed.toLowerCase() == 'undefined') {
      return null;
    }
    if (trimmed.startsWith('data:image')) return trimmed;

    // Detect corrupted URL from previous versions (e.g. https://urbantutors.pro/data/user/...)
    if (trimmed.contains('urbantutors.pro/data/') ||
        trimmed.contains('urbantutors.pro/storage/') ||
        trimmed.contains('urbantutors.pro/var/')) {
      for (final marker in ['/data/', '/storage/', '/var/']) {
        final idx = trimmed.indexOf(marker);
        if (idx != -1) {
          final localPath = trimmed.substring(idx);
          if (File(localPath).existsSync()) return localPath;
        }
      }
      return null;
    }

    // Existing local file on device
    if (File(trimmed).existsSync() ||
        trimmed.startsWith('/data/') ||
        trimmed.startsWith('/storage/') ||
        trimmed.startsWith('/var/') ||
        trimmed.startsWith('/private/') ||
        trimmed.startsWith('/Users/')) {
      return trimmed;
    }

    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final cleanPath = trimmed.replaceAll(r'\', '/');
    final normalized =
        cleanPath.startsWith('/') ? cleanPath.substring(1) : cleanPath;
    return 'https://urbantutors.pro/$normalized';
  }

  Future<void> _hydrate() async {
    final p = _p.adminProfileData.value;
    if (p == null) {
      final cachedEmail = await StorageService.getUserEmail();
      if (cachedEmail != null &&
          cachedEmail.isNotEmpty &&
          cachedEmail.toLowerCase() != 'null' &&
          _emailCtrl.text.isEmpty) {
        if (mounted) setState(() => _emailCtrl.text = cachedEmail);
      }
      final cachedLogo = await StorageService.getAgencyLogo();
      if (cachedLogo != null &&
          cachedLogo.isNotEmpty &&
          _agencyLogoUrl == null) {
        final resolved = _resolveImageUrl(cachedLogo);
        if (resolved != null && mounted) {
          setState(() => _agencyLogoUrl = resolved);
        }
      }
      return;
    }
    debugPrint("all Admin Profile Data $p");

    if (!mounted) return;

    final resolvedProfilePic = _resolveImageUrl(p.profilePicture);
    var resolvedAgencyLogo = _resolveImageUrl(p.agencyLogo);

    if (resolvedAgencyLogo != null &&
        resolvedAgencyLogo.isNotEmpty &&
        !resolvedAgencyLogo.startsWith('/data/') &&
        !resolvedAgencyLogo.startsWith('/storage/')) {
      await StorageService.saveAgencyLogo(resolvedAgencyLogo);
    } else {
      final cachedLogo = await StorageService.getAgencyLogo();
      if (cachedLogo != null && cachedLogo.isNotEmpty) {
        final resolved = _resolveImageUrl(cachedLogo);
        if (resolved != null && resolved.isNotEmpty) {
          resolvedAgencyLogo = resolved;
        }
      }
      if (resolvedAgencyLogo == null || resolvedAgencyLogo.isEmpty) {
        if (_agencyLogo != null) {
          resolvedAgencyLogo = _agencyLogo!.path;
        } else if (_agencyLogoUrl != null && _agencyLogoUrl!.isNotEmpty) {
          resolvedAgencyLogo = _agencyLogoUrl;
        }
      }
    }

    final serverEmail = (p.email ?? '').toString().trim();
    String finalEmail =
        (serverEmail.toLowerCase() == 'null') ? '' : serverEmail;
    if (finalEmail.isNotEmpty) {
      await StorageService.saveUserEmail(finalEmail);
    } else {
      final cachedEmail = await StorageService.getUserEmail();
      if (cachedEmail != null &&
          cachedEmail.isNotEmpty &&
          cachedEmail.toLowerCase() != 'null') {
        finalEmail = cachedEmail;
      }
    }

    // Populate text controllers if server returned values
    setState(() {
      _fullNameCtrl.text =
          (p.fullName ?? p.tutorburoName ?? '').toString().trim();
      _agencyNameCtrl.text = (p.agencyName ?? '').toString().trim();
      _phoneCtrl.text = (p.phone ?? p.tutorburoMobile ?? '').toString().trim();
      if (finalEmail.isNotEmpty) {
        _emailCtrl.text = finalEmail;
      }
      _localityCtrl.text = (p.location ?? '').toString().trim();
      _bussinessInYearCtrl.text = (p.yearInBussiness?.toString() ?? '').trim();
      _fbPageLinkCtrl.text = (p.fbLink ?? '').toString();
      _instaLinkCtrl.text = (p.instaLink ?? '').toString();
      _teleLinkCtrl.text = (p.telLink ?? '').toString();

      _accountHolderNameCtrl.text =
          (p.accountHolderName ?? '').toString().trim();
      _bankNameCtrl.text = (p.bankName ?? '').toString().trim();
      _accountNumberCtrl.text = (p.accountNumber ?? '').toString().trim();
      _ifscCodeCtrl.text = (p.ifscCode ?? '').toString().trim();

      if (resolvedProfilePic != null && resolvedProfilePic.isNotEmpty) {
        _profileImageUrl = resolvedProfilePic;
      }
      if (resolvedAgencyLogo != null && resolvedAgencyLogo.isNotEmpty) {
        _agencyLogoUrl = resolvedAgencyLogo;
      }

      _latitude = p.latitude;
      _longitude = p.longitude;
      _placeId = p.placeId;
      _zipcodeCtrl.text = (p.pincode ?? '').toString();

      stateVal = (p.state ?? stateVal)?.toString();
      debugPrint(
          "Hydrated Location: ${_localityCtrl.text}, Zip: ${_zipcodeCtrl.text}");
    });
  }

  Future<String?> _fileToBase64(XFile? file) async {
    if (file == null) return null;
    final bytes = await File(file.path).readAsBytes();
    String ext = file.path.split('.').last.toLowerCase();
    if (ext == 'jpg') ext = 'jpeg';
    return "data:image/$ext;base64,${base64Encode(bytes)}";
  }

  num _toNum(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v;
    return num.tryParse(v.toString()) ?? 0;
  }

  // Providers
  ImageProvider? _profileImageProvider() {
    if (_profileImage != null) return FileImage(File(_profileImage!.path));
    if (_profileImageUrl != null && _profileImageUrl!.isNotEmpty) {
      final url = _profileImageUrl!.trim();
      if (url.startsWith('data:image')) {
        try {
          final commaIdx = url.indexOf(',');
          if (commaIdx != -1) {
            final b64 = url.substring(commaIdx + 1);
            return MemoryImage(base64Decode(b64));
          }
        } catch (_) {}
      }
      if (File(url).existsSync()) {
        return FileImage(File(url));
      }
      if (url.contains('urbantutors.pro/data/') ||
          url.contains('urbantutors.pro/storage/')) {
        for (final m in ['/data/', '/storage/']) {
          final idx = url.indexOf(m);
          if (idx != -1 && File(url.substring(idx)).existsSync()) {
            return FileImage(File(url.substring(idx)));
          }
        }
        return null;
      }
      if (url.startsWith('http://') || url.startsWith('https://')) {
        return NetworkImage(url);
      }
      final clean = url.replaceAll(r'\', '/');
      final normalized = clean.startsWith('/') ? clean.substring(1) : clean;
      return NetworkImage('https://urbantutors.pro/$normalized');
    }
    return null;
  }

  ImageProvider? _agencyLogoProvider() {
    if (_agencyLogo != null) return FileImage(File(_agencyLogo!.path));
    if (_agencyLogoUrl != null && _agencyLogoUrl!.isNotEmpty) {
      final url = _agencyLogoUrl!.trim();
      if (url.startsWith('data:image')) {
        try {
          final commaIdx = url.indexOf(',');
          if (commaIdx != -1) {
            final b64 = url.substring(commaIdx + 1);
            return MemoryImage(base64Decode(b64));
          }
        } catch (_) {}
      }
      if (File(url).existsSync()) {
        return FileImage(File(url));
      }
      if (url.contains('urbantutors.pro/data/') ||
          url.contains('urbantutors.pro/storage/')) {
        for (final m in ['/data/', '/storage/']) {
          final idx = url.indexOf(m);
          if (idx != -1 && File(url.substring(idx)).existsSync()) {
            return FileImage(File(url.substring(idx)));
          }
        }
        return null;
      }
      if (url.startsWith('http://') || url.startsWith('https://')) {
        return NetworkImage(url);
      }
      final clean = url.replaceAll(r'\', '/');
      final normalized = clean.startsWith('/') ? clean.substring(1) : clean;
      return NetworkImage('https://urbantutors.pro/$normalized');
    }
    return null;
  }
}
