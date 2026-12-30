part of 'tutor_profile.dart';

abstract class _TutorProfileBase extends State<TutorProfile> {
  // Controllers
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

  late final CoinsController _c;

  // Form state
  final _formKey = GlobalKey<FormState>();

  bool _saving = false;

  // Text fields
  final _nameCtrl = TextEditingController();

  String? _lastSavedName;

  final _emailCtrl = TextEditingController();

  final _localityCtrl = TextEditingController();

  final _expCtrl = TextEditingController();

  final _qualificationCtrl = TextEditingController();

  final _fbPageLinkCtrl = TextEditingController();

  final _instaLinkCtrl = TextEditingController();

  final _teleLinkCtrl = TextEditingController();

  final _zipcodeCtrl = TextEditingController();

  // Fee Options
  final List<int> minOptions = [for (int v = 100; v <= 1000; v += 100) v];

  final List<int> maxOptionsBase = [for (int v = 300; v <= 3000; v += 100) v];

  /// [v] if it is one of [options], otherwise null. Dropdowns throw when
  /// their value is not among their items, so server values must be checked.
  T? _oneOf<T>(T? v, List<T> options) =>
      (v != null && options.contains(v)) ? v : null;

  int? selectedFeeMin;

  int? selectedFeeMax;

  // Multi-select state
  final List<int> _selBoardIds = [];

  final List<int> _selClassIds = [];

  final List<int> _selSubjectIds = [];

  // Cached name lookups from tutor profile to prevent missing names / '#$id'
  final Map<int, String> _knownBoardNames = {};

  final Map<int, String> _knownClassNames = {};

  final Map<int, String> _knownSubjectNames = {};

  // Mode & State
  // Values accepted by the server (it rejects 'Any').
  static const _modes = <String>['Online', 'Offline', 'Both'];

  String? modeVal;

  // Image picker
  final ImagePicker _picker = ImagePicker();

  XFile? _profileImage;

  String? _profileImageUrl;

  // ID verification state
  static const _idTypes = ['Aadhar', 'Voter ID', 'Passport'];

  String? selectedIdType = 'Aadhar';

  XFile? _frontIdImage;

  String? _frontIdUrl;

  XFile? _backIdImage;

  String? _backIdUrl;

  // Location
  String? _latitude;

  String? _longitude;

  String? _placeId;

  bool _locLoading = false;

  // Misc
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  final List<Worker> _workers = [];

  @override
  void initState() {
    super.initState();

    final cachedMode = StorageService.cachedTeachingMode;
    if (cachedMode != null && cachedMode.trim().isNotEmpty) {
      modeVal = _normalizeMode(cachedMode);
    }

    final cachedIdType = StorageService.cachedIdType;
    if (cachedIdType != null && cachedIdType.trim().isNotEmpty) {
      selectedIdType = _normalizeIdType(cachedIdType) ?? 'Aadhar';
    }

    _c = Get.isRegistered<CoinsController>()
        ? Get.find<CoinsController>()
        : Get.put(CoinsController());
    WidgetsBinding.instance.addPostFrameCallback((_) => _c.refreshAll());

    // fetch master data and profile
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _master.fetchMasterData();
      await _p.fetchProfileForTutor();
      if (mounted) await _hydrate();
    });

    _workers.add(ever(_p.tutorprofileData, (_) async {
      if (mounted) await _hydrate();
    }));
    // Only the board names come from here; hydrating again would undo what the
    // tutor has changed but not saved yet.
    _workers.add(ever(_master.masterData, (_) {
      if (mounted) setState(_rememberBoardNames);
    }));

    // React to LeadMetaController classes and subjects updates
    _workers.add(ever(_leadMeta.classes, (_) {
      for (final c in _leadMeta.classes) {
        if (c.className.isNotEmpty) {
          _knownClassNames[c.classId] = c.className;
        }
      }
      if (mounted) setState(() {});
    }));
    _workers.add(ever(_leadMeta.subjects, (_) {
      for (final s in _leadMeta.subjects) {
        if (s.subjectName.isNotEmpty) {
          _knownSubjectNames[s.subjectId] = s.subjectName;
        }
      }
      if (mounted) setState(() {});
    }));
    _workers.add(ever(_leadMeta.isFetchingClasses, (_) {
      if (mounted) setState(() {});
    }));
    _workers.add(ever(_leadMeta.isFetchingSubjects, (_) {
      if (mounted) setState(() {});
    }));
  }

  @override
  void dispose() {
    for (final w in _workers) {
      w.dispose();
    }
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _localityCtrl.dispose();
    _expCtrl.dispose();
    _qualificationCtrl.dispose();
    _fbPageLinkCtrl.dispose();
    _instaLinkCtrl.dispose();
    _teleLinkCtrl.dispose();
    _zipcodeCtrl.dispose();
    super.dispose();
  }

  String? _resolveImageUrl(String? path) {
    if (path == null || path.isEmpty) return null;
    if (path.startsWith('http')) return path;
    final cleanPath = path.startsWith('/') ? path.substring(1) : path;
    return 'https://urbantutors.pro/$cleanPath';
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
          if (item is Map) {
            final b = item['board_id'] ?? item['boardId'];
            final c = item['class_id'] ??
                item['classId'] ??
                item['course_id'] ??
                item['courseId'];
            final s = item['subject_id'] ?? item['subjectId'];
            final bName = item['board_name'] ??
                item['boardName'] ??
                item['board_lable'] ??
                item['board_label'];
            final cName = item['class_name'] ??
                item['className'] ??
                item['ClassName'] ??
                item['course_name'] ??
                item['courseName'];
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
      _rememberBoardNames();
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

  void _rememberBoardNames() {
    for (final b in _master.masterData.value?.data.boardLead ?? const []) {
      if (b.boardLabel.toString().trim().isNotEmpty) {
        _knownBoardNames[b.boardId] = b.boardLabel.toString().trim();
      }
    }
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

  /// The profile the form was last filled from.
  TutorProfileData? _hydratedProfile;

  Future<void> _hydrate() async {
    final p = _p.tutorprofileData.value;
    if (p == null || identical(p, _hydratedProfile)) return;
    _hydratedProfile = p;

    var lists = _listFromTeachingDetails(p.teachingDetails);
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
      selectedFeeMin = _oneOf(p.minAmount?.toInt() ?? 0, minOptions);
      selectedFeeMax = _oneOf(p.maxAmount?.toInt() ?? 0, maxOptionsBase);

      final serverName = (p.teacherName ?? '').toString().trim();
      final cached = StorageService.cachedUserName?.trim();
      bool isGeneric(String? s) =>
          s == null ||
          s.trim().isEmpty ||
          s.trim().toLowerCase() == 'user' ||
          s.trim().toLowerCase() == 'tutor' ||
          s.trim().toLowerCase() == 'urban user';

      final effectiveName =
          (_lastSavedName != null && !isGeneric(_lastSavedName))
              ? _lastSavedName!
              : (cached != null && !isGeneric(cached)
                  ? cached
                  : (!isGeneric(serverName) ? serverName : ''));

      if (effectiveName.isNotEmpty) {
        _nameCtrl.text = effectiveName;
      } else {
        StorageService.getUserName().then((stored) {
          if (stored != null && !isGeneric(stored) && mounted) {
            setState(() {
              _nameCtrl.text = stored.trim();
            });
          } else if (serverName.isNotEmpty &&
              !isGeneric(serverName) &&
              mounted) {
            setState(() {
              _nameCtrl.text = serverName;
            });
          }
        });
      }
      _emailCtrl.text = (p.email ?? '').toString().trim();
      _localityCtrl.text = (p.location ?? '').toString().trim();
      _expCtrl.text = (p.experienceYears?.toString() ?? '').toString();
      _qualificationCtrl.text = (p.qualification ?? '').toString();
      _fbPageLinkCtrl.text = (p.fbLink ?? '').toString();
      _instaLinkCtrl.text = (p.instaLink ?? '').toString();
      _teleLinkCtrl.text = (p.whLink ?? '').toString();
      _zipcodeCtrl.text = (p.pincode ?? '').toString();

      String? rawMode = (p.mode ?? '').toString().trim();
      final cachedMode = StorageService.cachedTeachingMode;
      final modeToUse = rawMode.isNotEmpty
          ? rawMode
          : (cachedMode != null && cachedMode.trim().isNotEmpty
              ? cachedMode
              : (modeVal ?? 'Online'));
      final normalizedMode = _normalizeMode(modeToUse);

      _profileImageUrl = _resolveImageUrl(p.profilePicture);
      _frontIdUrl = _resolveImageUrl(p.frontId);
      _backIdUrl = _resolveImageUrl(p.frontBack);
      final cachedIdType = StorageService.cachedIdType;
      selectedIdType = _normalizeIdType(p.idType) ??
          (cachedIdType != null && cachedIdType.isNotEmpty
              ? _normalizeIdType(cachedIdType)
              : 'Aadhar') ??
          'Aadhar';

      setState(() {
        modeVal = normalizedMode;
      });
    });
  }

  Future<String?> _fileToBase64(XFile? file) async {
    if (file == null) return null;
    final bytes = await File(file.path).readAsBytes();
    final ext = file.path.split('.').last.toLowerCase();
    return "data:image/$ext;base64,${base64Encode(bytes)}";
  }

  num _toNum(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v;
    return num.tryParse(v.toString()) ?? 0;
  }

  ImageProvider? _avatarProvider() {
    if (_profileImage != null) return FileImage(File(_profileImage!.path));
    if (_profileImageUrl != null && _profileImageUrl!.isNotEmpty) {
      return NetworkImage(_profileImageUrl!);
    }
    return null;
  }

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

  String? _normalizeIdType(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final clean = raw.trim().toLowerCase();
    if (clean == 'voterid' || clean == 'voter id' || clean == 'voter') {
      return 'Voter ID';
    }
    if (clean == 'aadhar' || clean == 'aadhaar') return 'Aadhar';
    if (clean == 'passport') return 'Passport';
    return _oneOf(raw.trim(), _idTypes);
  }

  String _toApiIdType(String? idType) {
    if (idType == null || idType.trim().isEmpty) return 'Aadhar';
    final clean = idType.trim().toLowerCase();
    if (clean == 'voter id' || clean == 'voterid' || clean == 'voter') {
      return 'Voter ID';
    }
    if (clean == 'aadhar' || clean == 'aadhaar') return 'Aadhar';
    if (clean == 'passport') return 'Passport';
    return idType.trim();
  }

  List<OptionInt> _boardOptions() {
    final map = <int, OptionInt>{};
    for (final b in _master.masterData.value?.data.boardLead ?? []) {
      final bid = (b.boardId is int)
          ? b.boardId as int
          : int.tryParse('${b.boardId}') ?? 0;
      if (bid > 0) {
        map[bid] = OptionInt(bid, b.boardLabel ?? '');
      }
    }
    for (final entry in _knownBoardNames.entries) {
      map.putIfAbsent(entry.key, () => OptionInt(entry.key, entry.value));
    }
    return map.values.toList();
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

  List<String> _labelsFor(List<int> selectedIds, List<OptionInt> all,
      {Map<int, String>? fallbackNames}) {
    final map = {for (final o in all) o.id: o.label};
    return selectedIds
        .map((id) {
          final label = map[id] ?? fallbackNames?[id];
          if (label != null && label.trim().isNotEmpty) return label.trim();
          return '';
        })
        .where((s) => s.isNotEmpty)
        .toList();
  }
}
