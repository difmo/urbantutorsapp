part of 'tutor_profile_form.dart';

abstract class _TutorProfileFormScreenBase
    extends State<TutorProfileFormScreen> {
  // Form key
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  // Text controllers
  final TextEditingController nameController = TextEditingController();

  final TextEditingController emailController = TextEditingController();

  final TextEditingController localityController = TextEditingController();

  final _qualificationCtrl = TextEditingController();

  final TextEditingController pinCodeController = TextEditingController();

  final TextEditingController priceController = TextEditingController();

  final TextEditingController experienceController = TextEditingController();

  // Controllers (single, consistent set)
  final ProfileUpdateController _p = Get.isRegistered<ProfileUpdateController>()
      ? Get.find<ProfileUpdateController>()
      : Get.put(ProfileUpdateController());

  final MasterDataController _master = Get.isRegistered<MasterDataController>()
      ? Get.find<MasterDataController>()
      : Get.put(MasterDataController());

  final LeadMetaController _leadMeta = Get.isRegistered<LeadMetaController>()
      ? Get.find<LeadMetaController>()
      : Get.put(LeadMetaController());

  final LocationController _loc = Get.isRegistered<LocationController>()
      ? Get.find<LocationController>()
      : Get.put(LocationController());

  // Multi-select state
  final List<int> _selBoardIds = [];

  final List<int> _selClassIds = [];

  final List<int> _selSubjectIds = [];

  // Other form bits
  String? selectedState;

  String? selectedIdType = 'Aadhar';

  String? selectedIdMode;

  String? selectedIdExperienceInYears;

  String? _profileImageUrl;

  String? _frontIdUrl;

  String? _backIdUrl;

  // Location data
  String? _latitude;

  String? _longitude;

  String? _placeId;

  int? selectedFeeMin;

  int? selectedFeeMax;

  final List<int> minOptions = [for (int v = 100; v <= 1000; v += 100) v];

  final List<int> maxOptionsBase = [for (int v = 300; v <= 3000; v += 100) v];

  /// [v] if it is one of [options], otherwise null. Dropdowns throw when
  /// their value is not among their items, so server values must be checked.
  T? _oneOf<T>(T? v, List<T> options) =>
      (v != null && options.contains(v)) ? v : null;

  String? _normalizeIdType(String? raw) {
    if (raw == null) return null;
    final clean = raw.trim().toLowerCase();
    if (clean == 'voterid' || clean == 'voter id' || clean == 'voter') {
      return 'Voter ID';
    }
    if (clean == 'aadhar') return 'Aadhar';
    if (clean == 'passport') return 'Passport';
    return _oneOf(raw, const ['Aadhar', 'Voter ID', 'Passport']);
  }

  String _toApiIdType(String? idType) {
    if (idType == null || idType.isEmpty) return 'Aadhar';
    final clean = idType.trim().toLowerCase();
    if (clean == 'voter id' || clean == 'voterid' || clean == 'voter') {
      return 'Voter ID';
    }
    if (clean == 'aadhar' || clean == 'aadhaar') return 'Aadhar';
    if (clean == 'passport') return 'Passport';
    return idType.trim();
  }

  // Values accepted by the server (it rejects 'Any').
  static const _modes = <String>['Online', 'Offline', 'Both'];

  String? modeVal;

  // Cached name lookups to prevent missing class/subject names
  final Map<int, String> _knownBoardNames = {};

  final Map<int, String> _knownClassNames = {};

  final Map<int, String> _knownSubjectNames = {};

  String _normalizeMode(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      final cached = StorageService.cachedTeachingMode;
      if (cached != null && cached.trim().isNotEmpty) {
        return _normalizeMode(cached);
      }
      return 'Online';
    }
    final low = raw.trim().toLowerCase();
    if ((low.contains('online') && low.contains('offline')) ||
        low == 'both' ||
        low == 'any' ||
        low.contains('both')) {
      return 'Both';
    }
    if (low.contains('offline')) {
      return 'Offline';
    }
    if (low.contains('online')) {
      return 'Online';
    }
    return 'Online';
  }

  final ImagePicker _picker = ImagePicker();

  XFile? _profileImage;

  XFile? _frontIdImage;

  XFile? _backIdImage;

  bool _overlayLoading = false;

  // Validation error flags for multi-selects / id images
  bool _boardError = false;

  bool _classError = false;

  bool _subjectError = false;

  bool _profileImageError = false;

  bool _frontIdError = false;

  bool _backIdError = false;

  // GetX workers (dispose later)
  late final Worker _wTutorData;

  late final Worker _wStudentData;

  late final Worker _wRouteOnce;

  late final Worker _wMasterData;

  late final Worker _wIsFetchingClasses;

  late final Worker _wIsFetchingSubjects;

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
    // initial fetches
    _p.fetchProfileForTutor();
    _master.fetchMasterData();

    // react to tutor profile changes
    _wTutorData = ever(_p.tutorprofileData, (teacher) async {
      AppLog.i('[UI] tutorprofileData changed');
      if (!mounted || teacher == null) return;
      nameController.text = teacher.teacherName ?? '';
      emailController.text = teacher.email ?? '';
      localityController.text = teacher.location ?? '';
      pinCodeController.text = teacher.pincode ?? '';

      priceController.text = teacher.minAmount?.toString() ?? '';
      selectedFeeMin = _oneOf(teacher.minAmount?.toInt() ?? 300, minOptions);
      selectedFeeMax =
          _oneOf(teacher.maxAmount?.toInt() ?? 500, maxOptionsBase);
      selectedIdType =
          _normalizeIdType(teacher.idType) ?? selectedIdType ?? 'Aadhar';
      // Normalize mode cleanly
      final serverMode = (teacher.mode ?? '').trim();
      final cachedMode = StorageService.cachedTeachingMode;
      final modeToUse = serverMode.isNotEmpty
          ? serverMode
          : (cachedMode != null && cachedMode.trim().isNotEmpty
              ? cachedMode
              : (selectedIdMode ?? 'Online'));
      selectedIdMode = _normalizeMode(modeToUse);

      setState(() {});
    });

    // hydrate from student profile (legacy fields, etc.)
    _wStudentData = ever(_p.tutorprofileData, (_) async => await _hydrate());

    // single routing decision when tutorprofileData first arrives
    _wRouteOnce = once(_p.tutorprofileData, (student) {
      if (!mounted || student == null) return;
      final status = student.profileStatus;
      if (status == 0) {
        // stay here (incomplete)
      } else if (status == 1) {
        Get.offAll(() => const TeacherPendingScreen());
      } else if (status == 2) {
        Get.offAll(() => const TutorDashboard());
      } else {
        Get.offAll(() => const WelcomeScreen());
      }
    });

    // reflect master data changes
    _wMasterData = ever(_master.masterData, (val) {
      final boards = val?.data.boardLead ?? [];
      AppLog.i('[UI] masterData updated, boards=${boards.length}');
      if (!mounted) return;
      setState(() {});
    });

    _wIsFetchingClasses = ever(_leadMeta.isFetchingClasses, (_) {
      if (mounted) setState(() {});
    });
    _wIsFetchingSubjects = ever(_leadMeta.isFetchingSubjects, (_) {
      if (mounted) setState(() {});
    });
  }

  String? _resolveImageUrl(String? path) {
    if (path == null || path.isEmpty) return null;
    if (path.startsWith('http')) return path;
    return 'https://urbantutors.pro/$path';
  }

  List<int> _uniqueInts(Iterable<int?> items) {
    final s = <int>{};
    for (final i in items) {
      if (i != null && i > 0) s.add(i);
    }
    return s.toList();
  }

  Map<String, List<int>> _listFromTeachingDetails(dynamic teachingDetails) {
    final List<int?> boards = [];
    final List<int?> classes = [];
    final List<int?> subjects = [];

    if (teachingDetails is Iterable) {
      for (final item in teachingDetails) {
        try {
          if (item is TeachingDetails) {
            if (item.boardId != null) {
              boards.add(item.boardId);
              if (item.boardName != null && item.boardName!.trim().isNotEmpty) {
                _knownBoardNames[item.boardId!] = item.boardName!.trim();
              }
            }
            if (item.classId != null) {
              classes.add(item.classId);
              if (item.className != null && item.className!.trim().isNotEmpty) {
                _knownClassNames[item.classId!] = item.className!.trim();
              }
            }
            if (item.subjectId != null) {
              subjects.add(item.subjectId);
              if (item.subjectName != null &&
                  item.subjectName!.trim().isNotEmpty) {
                _knownSubjectNames[item.subjectId!] = item.subjectName!.trim();
              }
            }
            continue;
          }

          if (item is Map<String, dynamic>) {
            final b = item['board_id'];
            final c = item['class_id'];
            final s = item['subject_id'];
            final bName =
                item['board_name'] ?? item['boardName'] ?? item['board_lable'];
            final cName =
                item['class_name'] ?? item['className'] ?? item['ClassName'];
            final sName = item['subject_name'] ??
                item['subjectname'] ??
                item['subjectName'] ??
                item['name'];

            if (b != null) {
              final bId = b is int ? b : int.tryParse(b.toString());
              if (bId != null) {
                boards.add(bId);
                if (bName != null && bName.toString().trim().isNotEmpty) {
                  _knownBoardNames[bId] = bName.toString().trim();
                }
              }
            }
            if (c != null) {
              final cId = c is int ? c : int.tryParse(c.toString());
              if (cId != null) {
                classes.add(cId);
                if (cName != null && cName.toString().trim().isNotEmpty) {
                  _knownClassNames[cId] = cName.toString().trim();
                }
              }
            }
            if (s != null) {
              final sId = s is int ? s : int.tryParse(s.toString());
              if (sId != null) {
                subjects.add(sId);
                if (sName != null && sName.toString().trim().isNotEmpty) {
                  _knownSubjectNames[sId] = sName.toString().trim();
                }
              }
            }
            continue;
          }
        } catch (_) {}
      }
    }

    return {
      'board_id': _uniqueInts(boards),
      'class_id': _uniqueInts(classes),
      'subject_id': _uniqueInts(subjects),
    };
  }

  /// Loads the classes and subjects for the current selection and drops the
  /// ones that don't belong to it. Returns null (and keeps the selection) when
  /// they can't be loaded.
  Future<TeachingCatalog?> _syncTeaching({bool silent = false}) async {
    final catalog = await _leadMeta.loadTeachingCatalog(
        boardIds: _selBoardIds, classIds: _selClassIds);
    if (!mounted) return null;
    if (catalog == null) {
      if (!silent) _teachingLoadFailed();
      return null;
    }
    setState(() {
      for (final b in _master.masterData.value?.data.boardLead ?? const []) {
        if (b.boardLabel.toString().trim().isNotEmpty) {
          _knownBoardNames[b.boardId] = b.boardLabel.toString().trim();
        }
      }
      for (final c in catalog.classes) {
        _knownClassNames[c.classId] = c.className;
      }
      for (final s in catalog.subjects) {
        _knownSubjectNames[s.subjectId] = s.subjectName;
      }
      catalog.prune(
        selectedBoards: _selBoardIds,
        selectedClasses: _selClassIds,
        selectedSubjects: _selSubjectIds,
      );
    });
    return catalog;
  }

  void _teachingLoadFailed() {
    if (!mounted) return;
    Get.snackbar(
        'Error', 'Could not load classes and subjects. Please try again.',
        snackPosition: SnackPosition.BOTTOM);
  }

  /// Checks the teaching selection before saving. Returns null, after telling
  /// the tutor why, when it can't be saved.
  Future<TeachingCatalog?> _validTeachingCatalog() async {
    final catalog = await _syncTeaching();
    if (catalog == null) return null;
    String? problem;
    final missing = catalog.boardsWithoutClass(_selClassIds);
    final noSubject = catalog.classesWithoutSubject(
        _selClassIds, _selSubjectIds,
        boardNames: _knownBoardNames);
    if (_selBoardIds.isEmpty) {
      problem = 'Please select at least one board.';
    } else if (missing.isNotEmpty) {
      final names = missing.map((b) => _knownBoardNames[b] ?? 'board $b');
      problem = 'Select a class for ${names.join(', ')}, or remove that board.';
    } else if (_selSubjectIds.isEmpty) {
      problem = 'Please select at least one subject.';
    } else if (noSubject.isNotEmpty) {
      problem = 'Select a subject for ${noSubject.join(', ')}, '
          'or remove that class.';
    }
    if (problem == null) return catalog;
    Get.snackbar('Boards, classes and subjects', problem,
        snackPosition: SnackPosition.BOTTOM);
    return null;
  }

  List<OptionInt> _classOptions() => [
        for (final e in classLabels(_leadMeta.classes,
                boardNames: _knownBoardNames,
                showBoard: _selBoardIds.length > 1)
            .entries)
          OptionInt(e.key, e.value)
      ];

  List<OptionInt> _subjectOptions() => [
        for (final e in subjectLabels(_leadMeta.subjects,
                classLabels: {for (final c in _classOptions()) c.id: c.label})
            .entries)
          OptionInt(e.key, e.value)
      ];

  Future<void> _hydrate() async {
    final p = _p.tutorprofileData.value;
    var lists = _listFromTeachingDetails(p?.teachingDetails);
    if ((lists['subject_id'] ?? []).isEmpty) {
      final cachedTd = await StorageService.getTeachingDetails();
      if (cachedTd != null && cachedTd.isNotEmpty) {
        lists = _listFromTeachingDetails(cachedTd);
      }
    }
    final cachedNames = await StorageService.getKnownMetaNames();
    _knownBoardNames.addAll(cachedNames['boards'] ?? {});
    _knownClassNames.addAll(cachedNames['classes'] ?? {});
    _knownSubjectNames.addAll(cachedNames['subjects'] ?? {});

    _selBoardIds
      ..clear()
      ..addAll(lists['board_id'] ?? []);
    _selClassIds
      ..clear()
      ..addAll(lists['class_id'] ?? []);
    _selSubjectIds
      ..clear()
      ..addAll(lists['subject_id'] ?? []);

    if (_selBoardIds.isNotEmpty) await _syncTeaching(silent: true);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (p != null) {
        selectedFeeMin = _oneOf(p.minAmount?.toInt() ?? 0, minOptions);
        selectedFeeMax = _oneOf(p.maxAmount?.toInt() ?? 0, maxOptionsBase);

        nameController.text = (p.teacherName ?? '').toString().trim();
        emailController.text = (p.email ?? '').toString().trim();
        localityController.text = (p.location ?? '').toString().trim();
        experienceController.text =
            (p.experienceYears?.toString() ?? '').toString();
        _qualificationCtrl.text = (p.remark ?? '').toString();
        String? rawMode = (p.mode ?? '').toString().trim();
        final cachedMode = StorageService.cachedTeachingMode;
        final modeToUse = rawMode.isNotEmpty
            ? rawMode
            : (cachedMode != null && cachedMode.trim().isNotEmpty
                ? cachedMode
                : (selectedIdMode ?? 'Online'));
        final normalizedMode = _normalizeMode(modeToUse);

        _profileImageUrl = _resolveImageUrl(p.profilePicture);
        _frontIdUrl = _resolveImageUrl(p.frontId);
        _backIdUrl = _resolveImageUrl(p.frontBack);
        final rawIdType = p.idType;
        if (rawIdType != null && rawIdType.isNotEmpty) {
          selectedIdType =
              _normalizeIdType(rawIdType) ?? selectedIdType ?? 'Aadhar';
        }
        selectedIdMode = normalizedMode;
      }
      setState(() {});
    });
  }

  // Capitalize helpers
  String _capitalizeEach(String text) {
    return text.split(' ').map((word) {
      if (word.isEmpty) return '';
      return word[0].toUpperCase() + word.substring(1);
    }).join(' ');
  }

  @override
  void dispose() {
    // Dispose workers
    _wTutorData.dispose();
    _wStudentData.dispose();
    _wRouteOnce.dispose();
    _wMasterData.dispose();
    _wIsFetchingClasses.dispose();
    _wIsFetchingSubjects.dispose();

    // Dispose controllers
    nameController.dispose();
    emailController.dispose();
    localityController.dispose();
    experienceController.dispose();
    pinCodeController.dispose();
    super.dispose();
  }

  int? _expToInt(String? v) {
    if (v == null) return null;
    if (v.toLowerCase() == 'fresher') return 0;
    if (v == '10+') return 10;
    return int.tryParse(v);
  }

  // Get current location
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

      // Show loading indicator
      if (mounted) setState(() => _overlayLoading = true);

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
          if (postalCode != null && postalCode.isNotEmpty) {
            pinCodeController.text = postalCode;
          }
          _overlayLoading = false;
        });
        Get.snackbar('Success', 'Location retrieved successfully',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.green.shade100);
      }
    } catch (e) {
      if (mounted) setState(() => _overlayLoading = false);
      Get.snackbar('Error', 'Failed to get location: $e');
    }
  }
}
