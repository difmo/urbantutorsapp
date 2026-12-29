part of 'student_profile_screen.dart';

abstract class _StudentProfileScreenBase extends State<StudentProfileScreen> {
  // Controllers (late because we init in initState)
  late final ProfileUpdateController _p;

  final MasterDataController _master = Get.isRegistered<MasterDataController>()
      ? Get.find<MasterDataController>()
      : Get.put(MasterDataController());

  final LeadMetaController _leadMeta = Get.isRegistered<LeadMetaController>()
      ? Get.find<LeadMetaController>()
      : Get.put(LeadMetaController());

  final LocationController _loc = Get.isRegistered<LocationController>()
      ? Get.find<LocationController>()
      : Get.put(LocationController());

  // Form state
  final _formKey = GlobalKey<FormState>();

  bool _saving = false;

  // Text controllers
  final _nameCtrl = TextEditingController();

  final _mobileCtrl = TextEditingController();

  final _localityCtrl = TextEditingController();

  final pinCodeController = TextEditingController();

  // Location data
  String? _latitude;

  String? _longitude;

  String? _placeId;

  // selects
  int? _boardId;

  int? _classId;

  String? selectedBoardName = "Board";

  String? selectedClassName = 'Class';

  // Image picker
  final ImagePicker _picker = ImagePicker();

  XFile? _profileImage;

  String? _profileImageUrl;

  String? _resolveImageUrl(String? path) {
    if (path == null || path.isEmpty) return null;
    if (path.startsWith('http')) return path;
    // TODO: replace with your API base:
    const base = 'https://urbantutors.pro/';
    return '$base$path';
  }

  final List<Worker> _workers = [];

  @override
  void initState() {
    super.initState();
    _getCurrentLocation(quiet: true);

    // ProfileUpdateController (do NOT fetch twice)
    _p = Get.isRegistered<ProfileUpdateController>()
        ? Get.find<ProfileUpdateController>()
        : Get.put(ProfileUpdateController());

    // Fetch master data and profile then hydrate (single fetch)
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        if (_master.masterData.value == null) {
          await _master.fetchMasterData();
        }
        if (!_p.isLoading.value) {
          // single fetch after frame
          await _p.fetchProfileForStudent();
        }
        await _hydrate();
      } catch (e, st) {
        debugPrint('init hydrate error: $e\n$st');
      }
    });

    // Re-hydrate whenever the profile RX changes
    _workers.add(ever(_p.studentprofileData, (_) async {
      try {
        await _hydrate();
      } catch (e) {
        debugPrint('ever hydrate error: $e');
      }
    }));
  }

  Future<void> _hydrate() async {
    final p = _p.studentprofileData.value;
    if (p == null) {
      // clear fields if no profile
      if (mounted) {
        _nameCtrl.text = '';
        _mobileCtrl.text = '';
        _localityCtrl.text = '';
        pinCodeController.text = '';
        _profileImageUrl = null;
        _latitude = null;
        _longitude = null;
        _placeId = null;
        setState(() {
          _boardId = null;
          _classId = null;
        });
      }
      return;
    }

    // populate fields safely without wiping user's text with empty or default values
    final incomingName = (p.studentName ?? '').trim();
    if (incomingName.isNotEmpty && incomingName.toLowerCase() != 'user') {
      _nameCtrl.text = incomingName;
    } else if (_nameCtrl.text.trim().isEmpty) {
      final cached = StorageService.cachedUserName;
      if (cached != null &&
          cached.trim().isNotEmpty &&
          cached.trim().toLowerCase() != 'user') {
        _nameCtrl.text = cached.trim();
      }
    }

    final incomingMobile = (p.mobile ?? '').trim();
    if (incomingMobile.isNotEmpty && incomingMobile != '0000000000') {
      _mobileCtrl.text = incomingMobile;
    }

    if ((p.location ?? '').trim().isNotEmpty) {
      _localityCtrl.text = p.location!.trim();
    }

    // Load pincode
    if (p.pincode != null && p.pincode! > 0) {
      pinCodeController.text = p.pincode.toString();
    }

    // Load location data
    if ((p.latitude ?? '').isNotEmpty) _latitude = p.latitude;
    if ((p.longitude ?? '').isNotEmpty) _longitude = p.longitude;
    if ((p.placeId ?? '').isNotEmpty) _placeId = p.placeId;

    // Image from server
    if ((p.profilePicture ?? '').isNotEmpty) {
      _profileImageUrl = _resolveImageUrl(p.profilePicture);
    }

    // Resolve Board
    int? boardId = (p.boardId != null && p.boardId! > 0) ? p.boardId : _boardId;
    final boardName = (p.boardName ?? '').trim().toLowerCase();
    final boards = _master.masterData.value?.data.boardLead ?? const [];
    if (boardId == null && boardName.isNotEmpty) {
      for (final b in boards) {
        if (b.boardLabel.toString().trim().toLowerCase() == boardName) {
          boardId = b.boardId;
          break;
        }
      }
    }
    if (boardId != null) {
      for (final b in boards) {
        if (b.boardId == boardId) {
          selectedBoardName = b.boardLabel;
          break;
        }
      }
    } else if (p.boardName != null && p.boardName!.isNotEmpty) {
      selectedBoardName = p.boardName;
    }

    // Load classes for the board first, then set IDs
    int? classId =
        (p.courseId != null && p.courseId! > 0) ? p.courseId : _classId;
    if (boardId != null) {
      await _leadMeta.loadClasses(boardId);
      final className = (p.courseName ?? '').trim().toLowerCase();
      if (classId == null && className.isNotEmpty) {
        for (final c in _leadMeta.classes) {
          if (c.className.trim().toLowerCase() == className) {
            classId = c.classId;
            break;
          }
        }
      }
      if (classId != null) {
        for (final c in _leadMeta.classes) {
          if (c.classId == classId) {
            selectedClassName = c.className;
            break;
          }
        }
      } else if (p.courseName != null && p.courseName!.isNotEmpty) {
        selectedClassName = p.courseName;
      }
    }

    if (!mounted) return;
    setState(() {
      _boardId = boardId;
      _classId = classId;
    });
  }

  @override
  void dispose() {
    for (final w in _workers) {
      w.dispose();
    }
    _nameCtrl.dispose();
    _mobileCtrl.dispose();
    _localityCtrl.dispose();
    pinCodeController.dispose();
    super.dispose();
  }

  // Get current location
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
        _placeId = place.locality.isNotEmpty
            ? place.locality
            : '${place.latitude},${place.longitude}';
      }
      if (place.pincode.isNotEmpty &&
          (!quiet || pinCodeController.text.trim().isEmpty)) {
        pinCodeController.text = place.pincode;
      }
      if (place.locality.isNotEmpty &&
          (!quiet || _localityCtrl.text.trim().isEmpty)) {
        _localityCtrl.text = place.locality;
      }
    });
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(source: source, imageQuality: 80);
      if (picked != null) {
        if (!mounted) return;
        setState(() => _profileImage = picked);
      }
    } catch (e) {
      debugPrint('Image pick error: $e');
    } finally {
      if (mounted) Navigator.pop(context);
    }
  }

  void _showPickerOptions() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text("Camera"),
              onTap: () => _pickImage(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo),
              title: const Text("Gallery"),
              onTap: () => _pickImage(ImageSource.gallery),
            ),
            if (_profileImage != null)
              ListTile(
                leading:
                    const Icon(Icons.delete_outline, color: AppColors.danger),
                title: const Text("Remove"),
                onTap: () {
                  if (mounted) {
                    setState(() => _profileImage = null);
                    Navigator.pop(context);
                  }
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<String?> _fileToBase64(XFile? file) async {
    if (file == null) return null;
    try {
      final bytes = await File(file.path).readAsBytes();
      final ext = file.path.split('.').last.toLowerCase();
      return "data:image/$ext;base64,${base64Encode(bytes)}";
    } catch (e) {
      debugPrint('fileToBase64 error: $e');
      return null;
    }
  }

  ImageProvider? _avatarProvider() {
    if (_profileImage != null) return FileImage(File(_profileImage!.path));
    if (_profileImageUrl != null && _profileImageUrl!.isNotEmpty) {
      return NetworkImage(_profileImageUrl!);
    }
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    if (_boardId == null || _classId == null) {
      if (mounted) {
        notify('Missing info', 'Please select Board and Class');
      }
      return;
    }

    if (!mounted) return;
    setState(() => _saving = true);

    try {
      final uidStr = await StorageService.getUserId();
      final userId =
          (int.tryParse('$uidStr') != null && int.tryParse('$uidStr')! > 0)
              ? int.tryParse('$uidStr')!
              : (_p.studentprofileData.value?.id ?? 1);

      // Get pincode from controller
      final pincodeText = pinCodeController.text.trim();
      final pincode = int.tryParse(pincodeText) ?? 0;

      // Use GPS location data if available, otherwise try LocationController
      String placeId = _placeId ?? '';
      String latitude = _latitude ?? '';
      String longitude = _longitude ?? '';

      final profileBase64 = await _fileToBase64(_profileImage);

      final newName = _nameCtrl.text.trim();
      final newMobile = _mobileCtrl.text.trim();
      final boards = _master.masterData.value?.data.boardLead ?? const [];
      String currentBoardName = selectedBoardName ?? '';
      for (final b in boards) {
        if (b.boardId == _boardId) {
          currentBoardName = b.boardLabel;
          break;
        }
      }
      String currentClassName = selectedClassName ?? '';
      for (final c in _leadMeta.classes) {
        if (c.classId == _classId) {
          currentClassName = c.className;
          break;
        }
      }

      final stored = _p.studentprofileData.value;

      // A subject id belongs to one class, so after a class change the stored
      // id has to be swapped for the same subject in the new class.
      int? subjectId = stored?.subjectId;
      if (subjectId != null && subjectId > 0) {
        try {
          subjectId = await _leadMeta.subjectForClass(
            boardId: _boardId!,
            classId: _classId!,
            currentId: subjectId,
            name: stored?.subjectName ?? '',
          );
        } catch (e) {
          if (_classId != stored?.courseId) rethrow;
          // Class unchanged: the stored subject is still the right one.
        }
      }

      final req = {
        'user_id': userId,
        'student_name': newName,
        'name': newName,
        'full_name': newName,
        'mobile': newMobile,
        'phone': newMobile,
        'board_id': _boardId,
        'board_name': currentBoardName,
        'course_id': _classId,
        'class_id': _classId,
        'course_name': currentClassName,
        'class_name': currentClassName,
        // Server requires 'price' to be at least 300.
        // Preserve user's existing budget if valid, otherwise fallback to 300.
        'price': (() {
          final rawPrice = (stored?.price ?? '').toString().trim();
          final parsedPrice = double.tryParse(rawPrice) ?? 0.0;
          return parsedPrice >= 300 ? parsedPrice.round() : 300;
        })(),
        'location': _localityCtrl.text.trim(),
        'pincode': pincode,
        'remark': '', // Can be used for additional notes
        if (subjectId != null && subjectId > 0) 'subject_id': subjectId,
        if ((stored?.state ?? '').isNotEmpty) 'state': stored!.state,
        // New photo → base64; otherwise resend the stored path so the
        // existing photo is kept (an empty value could clear it).
        if (profileBase64 != null)
          'profile_picture': profileBase64
        else if ((stored?.profilePicture ?? '').isNotEmpty)
          'profile_picture': stored!.profilePicture,
        'place_id': placeId,
        'latitude': latitude,
        'longitude': longitude,
        'profile_status': 2,
        'status': 1,
        'is_verify': 1,
        'is_verified': 1,
        'verify': 1,
      };

      // The controller shows the server's success/failure message.
      final ok = await _p.updateStudentProfile(req);
      if (ok == true) {
        if (newName.isNotEmpty) {
          await StorageService.saveUserName(newName);
        }
        if (newMobile.isNotEmpty) {
          await StorageService.saveUserPhone(newMobile);
        }

        // re-fetch and re-hydrate
        await _p.fetchProfileForStudent();
        await _hydrate();

        if (mounted) setState(() => _profileImage = null);

        // Close edit profile screen so user returns to dashboard/drawer
        await Future.delayed(const Duration(milliseconds: 600));
        if (mounted && Navigator.canPop(context)) {
          Navigator.pop(context, true);
        }
      }
    } catch (e, st) {
      debugPrint('Failed saving profile: $e\n$st');
      if (mounted) {
        notify('Error', 'Failed to save: ${e.toString()}');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
