part of 'tutor_profile.dart';

abstract class _TutorProfileActions extends _TutorProfileBase {
  Future<void> _pickImage(ImageSource source, {String type = 'profile'}) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 70,
    );
    if (!mounted) return;
    if (picked != null) {
      setState(() {
        if (type == 'profile') _profileImage = picked;
        if (type == 'front') _frontIdImage = picked;
        if (type == 'back') _backIdImage = picked;
      });
    }
    if (mounted && Navigator.canPop(context)) Navigator.pop(context);
  }

  void _showPickerOptions({String type = 'profile'}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text("Camera"),
                onTap: () => _pickImage(ImageSource.camera, type: type)),
            ListTile(
                leading: const Icon(Icons.photo),
                title: const Text("Gallery"),
                onTap: () => _pickImage(ImageSource.gallery, type: type)),
            if ((type == 'profile' && _profileImage != null) ||
                (type == 'front' &&
                    (_frontIdImage != null ||
                        (_frontIdUrl != null && _frontIdUrl!.isNotEmpty))) ||
                (type == 'back' &&
                    (_backIdImage != null ||
                        (_backIdUrl != null && _backIdUrl!.isNotEmpty))))
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text("Remove"),
                onTap: () {
                  setState(() {
                    if (type == 'profile') _profileImage = null;
                    if (type == 'front') {
                      _frontIdImage = null;
                      _frontIdUrl = null;
                    }
                    if (type == 'back') {
                      _backIdImage = null;
                      _backIdUrl = null;
                    }
                  });
                  Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    );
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

      if (mounted) setState(() => _locLoading = true);

      Position position = await Geolocator.getCurrentPosition(
        locationSettings:
            const LocationSettings(accuracy: LocationAccuracy.high),
      );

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
            _zipcodeCtrl.text = postalCode;
          }
          _locLoading = false;
        });
        Get.snackbar('Success', 'Location retrieved successfully',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.green.shade100);
      }
    } catch (e) {
      if (mounted) setState(() => _locLoading = false);
      Get.snackbar('Error', 'Failed to get location: $e');
    }
  }

  Future<void> _save() async {
    if ((modeVal ?? '').isEmpty) {
      Get.snackbar('Teaching mode', 'Please select a teaching mode.',
          snackPosition: SnackPosition.BOTTOM);
      return;
    }
    if (!_formKey.currentState!.validate()) {
      Get.snackbar('Error', 'Please fill all required fields',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.redAccent,
          colorText: Colors.white);
      return;
    }

    setState(() => _saving = true);
    try {
      final uidStr = await StorageService.getUserId();
      final userId = int.tryParse('$uidStr') ?? 0;
      if (userId <= 0) {
        Get.snackbar('Error', 'No User ID Found',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.redAccent,
            colorText: Colors.white);
        return;
      }

      final profileBase64 = await _fileToBase64(_profileImage);
      final frontBase64 = await _fileToBase64(_frontIdImage);
      final backBase64 = await _fileToBase64(_backIdImage);
      final storedPicture = _p.tutorprofileData.value?.profilePicture;
      final storedFront = _p.tutorprofileData.value?.frontId;
      final storedBack = _p.tutorprofileData.value?.frontBack;
      final effectiveIdType =
          (_normalizeIdType(_p.tutorprofileData.value?.idType) ??
              selectedIdType ??
              StorageService.cachedIdType ??
              'Aadhar');
      final apiIdType = _toApiIdType(effectiveIdType);

      final boardIds = _uniqueInts(_selBoardIds);
      final classIds = _uniqueInts(_selClassIds);
      final subjectIds = _uniqueInts(_selSubjectIds);

      // Ensure all known names are populated before preparing payload
      for (final b in _boardOptions()) {
        if (b.label.trim().isNotEmpty) _knownBoardNames[b.id] = b.label.trim();
      }
      for (final c in _classOptions()) {
        if (c.label.trim().isNotEmpty) _knownClassNames[c.id] = c.label.trim();
      }
      for (final s in _subjectOptions()) {
        if (s.label.trim().isNotEmpty) {
          _knownSubjectNames[s.id] = s.label.trim();
        }
      }

      // Build subject-to-class and subject-to-board mapping
      final Map<int, Set<int>> subjectToClasses = {};
      final Map<int, Set<int>> subjectToBoards = {};

      for (final s in _leadMeta.subjects) {
        if (s.subjectId > 0) {
          if (s.classId != null && s.classId! > 0) {
            subjectToClasses.putIfAbsent(s.subjectId, () => {}).add(s.classId!);
          }
          if (s.boardId != null && s.boardId! > 0) {
            subjectToBoards.putIfAbsent(s.subjectId, () => {}).add(s.boardId!);
          }
        }
      }

      final List<dynamic> existingDetails = [
        ...(_p.tutorprofileData.value?.teachingDetails ?? []),
        ...((await StorageService.getTeachingDetails()) ?? []),
      ];
      for (final td in existingDetails) {
        int? sId, cId, bId;
        if (td is TeachingDetails) {
          sId = td.subjectId;
          cId = td.classId;
          bId = td.boardId;
        } else if (td is Map) {
          sId = td['subject_id'] is int
              ? td['subject_id']
              : int.tryParse(td['subject_id']?.toString() ?? '');
          cId = td['class_id'] is int
              ? td['class_id']
              : int.tryParse(td['class_id']?.toString() ?? '');
          bId = td['board_id'] is int
              ? td['board_id']
              : int.tryParse(td['board_id']?.toString() ?? '');
        }
        if (sId != null && sId > 0) {
          if (cId != null && cId > 0) {
            subjectToClasses.putIfAbsent(sId, () => {}).add(cId);
          }
          if (bId != null && bId > 0) {
            subjectToBoards.putIfAbsent(sId, () => {}).add(bId);
          }
        }
      }

      final List<String> boardNamesList = boardIds
          .map((b) {
            final name = _knownBoardNames[b] ??
                _master.masterData.value?.data.boardLead
                    .firstWhereOrNull((e) => e.boardId == b)
                    ?.boardLabel ??
                _p.tutorprofileData.value?.teachingDetails
                    .firstWhereOrNull((e) => e.boardId == b)
                    ?.boardName ??
                '';
            return name.trim();
          })
          .where((s) => s.isNotEmpty)
          .toList();

      final List<String> classNamesList = classIds
          .map((c) {
            final name = _knownClassNames[c] ??
                _leadMeta.classes
                    .firstWhereOrNull((e) => e.classId == c)
                    ?.className ??
                _p.tutorprofileData.value?.teachingDetails
                    .firstWhereOrNull((e) => e.classId == c)
                    ?.className ??
                '';
            return name.trim();
          })
          .where((s) => s.isNotEmpty)
          .toList();

      final List<String> subjectNamesList = subjectIds
          .map((s) {
            final name = _knownSubjectNames[s] ??
                _leadMeta.subjects
                    .firstWhereOrNull((e) => e.subjectId == s)
                    ?.subjectName ??
                _p.tutorprofileData.value?.teachingDetails
                    .firstWhereOrNull((e) => e.subjectId == s)
                    ?.subjectName ??
                '';
            final clean = name.split(' (').first.trim();
            return clean.isNotEmpty ? clean : name.trim();
          })
          .where((s) => s.isNotEmpty)
          .toList();

      final boardNamesJoined = boardNamesList.join(', ');
      final classNamesJoined = classNamesList.join(', ');
      final subjectNamesJoined = subjectNamesList.join(', ');
      final boardIdsStr = boardIds.join(',');
      final classIdsStr = classIds.join(',');
      final subjectIdsStr = subjectIds.join(',');

      final List<Map<String, dynamic>> teachingDetailsPayload = [];
      final Set<String> seenDetailCombos = {};

      void addDetail(int bId, int cId, int? sId) {
        final key = '$bId-$cId-${sId ?? 0}';
        if (seenDetailCombos.contains(key)) return;
        seenDetailCombos.add(key);

        String bName = _knownBoardNames[bId] ?? '';
        if (bName.isEmpty) {
          bName = _master.masterData.value?.data.boardLead
                  .firstWhereOrNull((e) => e.boardId == bId)
                  ?.boardLabel ??
              '';
        }
        if (bName.isEmpty) {
          bName = _p.tutorprofileData.value?.teachingDetails
                  .firstWhereOrNull((e) => e.boardId == bId)
                  ?.boardName ??
              '';
        }

        String cName = _knownClassNames[cId] ?? '';
        if (cName.isEmpty) {
          cName = _leadMeta.classes
                  .firstWhereOrNull((e) => e.classId == cId)
                  ?.className ??
              '';
        }
        if (cName.isEmpty) {
          cName = _p.tutorprofileData.value?.teachingDetails
                  .firstWhereOrNull((e) => e.classId == cId)
                  ?.className ??
              '';
        }

        String sName = '';
        if (sId != null && sId > 0) {
          sName = _leadMeta.subjects
                  .firstWhereOrNull((e) => e.subjectId == sId)
                  ?.subjectName ??
              '';
          if (sName.isEmpty) {
            sName = _knownSubjectNames[sId] ?? '';
          }
          if (sName.isEmpty) {
            sName = _p.tutorprofileData.value?.teachingDetails
                    .firstWhereOrNull((e) => e.subjectId == sId)
                    ?.subjectName ??
                '';
          }
          if (sName.contains(' (')) {
            sName = sName.split(' (').first.trim();
          }
        }

        final Map<String, dynamic> item = {
          "user_id": userId,
          "teacher_id": userId,
          "tutor_id": userId,
          "board_id": bId,
          "boardId": bId,
          "board_name": bName,
          "boardName": bName,
          "board_label": bName,
          "class_id": cId,
          "classId": cId,
          "course_id": cId,
          "courseId": cId,
          "class_name": cName,
          "className": cName,
          "course_name": cName,
          "courseName": cName,
          "status": 1,
          "is_verify": 1,
        };
        if (sId != null && sId > 0) {
          item["subject_id"] = sId;
          item["subjectId"] = sId;
          item["subject_name"] = sName;
          item["subjectName"] = sName;
          item["subjectname"] = sName;
          item["name"] = sName;
          item["all_subjects"] = subjectNamesJoined;
          item["subject_names"] = subjectNamesList;
          item["subject_ids"] = subjectIdsStr;
          item["subjects"] = subjectNamesJoined;
        }
        teachingDetailsPayload.add(item);
      }

      final targetBoards = boardIds.isNotEmpty ? boardIds : [1];
      final targetClasses = classIds.isNotEmpty ? classIds : [0];

      if (subjectIds.isNotEmpty) {
        for (final bId in targetBoards) {
          for (final sId in subjectIds) {
            // Find which class this subject belongs to
            final validClasses = (subjectToClasses[sId]?.isNotEmpty == true)
                ? subjectToClasses[sId]!
                    .where((c) => targetClasses.contains(c))
                    .toList()
                : <int>[];

            final classesToAssign =
                validClasses.isNotEmpty ? validClasses : targetClasses;

            for (final cId in classesToAssign) {
              addDetail(bId, cId, sId);
            }
          }

          // Ensure each targetClass has at least one entry
          for (final cId in targetClasses) {
            final hasEntry = teachingDetailsPayload
                .any((td) => td['board_id'] == bId && td['class_id'] == cId);
            if (!hasEntry) {
              addDetail(bId, cId, null);
            }
          }
        }
      } else {
        for (final bId in targetBoards) {
          for (final cId in targetClasses) {
            addDetail(bId, cId, null);
          }
        }
      }

      final experienceYears = int.tryParse(_expCtrl.text.trim()) ?? 0;
      final newName = _nameCtrl.text.trim();
      _lastSavedName = newName;

      final mobileNum = (_p.tutorprofileData.value?.mobile?.isNotEmpty == true)
          ? _p.tutorprofileData.value!.mobile!
          : (await StorageService.getUserPhoneNumber()) ?? '';
      final stateVal = (_p.tutorprofileData.value?.state?.isNotEmpty == true)
          ? _p.tutorprofileData.value!.state!
          : 'Delhi';
      final remarkVal = (_p.tutorprofileData.value?.remark?.isNotEmpty == true)
          ? _p.tutorprofileData.value!.remark!
          : 'Certified Tutor';

      final payload = {
        "user_id": userId,
        "id": userId,
        "teacher_id": userId,
        "teacher_user_id": userId,
        "teacher_name": newName,
        "teacherName": newName,
        "name": newName,
        "full_name": newName,
        "fullName": newName,
        "user_name": newName,
        "userName": newName,
        "tutor_name": newName,
        "email": _emailCtrl.text.trim(),
        "mobile": mobileNum,
        "phone": mobileNum,
        "contact": mobileNum,
        "mobile_no": mobileNum,
        "location": _localityCtrl.text.trim(),
        "city": _localityCtrl.text.trim(),
        "address": _localityCtrl.text.trim(),
        "state": stateVal,
        "pincode": _zipcodeCtrl.text.trim(),
        "qualification": _qualificationCtrl.text.trim(),
        "highest_qualification": _qualificationCtrl.text.trim(),
        "education": _qualificationCtrl.text.trim(),
        "min_amount": selectedFeeMin ?? 0,
        "max_amount": selectedFeeMax ?? 0,
        "price": (selectedFeeMax ?? 0).toDouble(),
        "fee": (selectedFeeMax ?? 0).toDouble(),
        "fees": (selectedFeeMax ?? 0).toDouble(),
        "hourly_rate": (selectedFeeMax ?? 0).toDouble(),
        "mode": modeVal ?? '',
        "teaching_mode": modeVal ?? '',
        "teachingMode": modeVal ?? '',
        "mode_of_teaching": modeVal ?? '',
        "class_mode": modeVal ?? '',
        "experience_years": experienceYears,
        "experience": experienceYears,
        "experience_year": experienceYears,
        "year_of_experience": experienceYears,
        "place_id": _placeId ?? '',
        "latitude": _latitude ?? '',
        "longitude": _longitude ?? '',
        // Boards
        "board_id": boardIds,
        "board_ids": boardIdsStr,
        "boards": boardIds,
        "boards_id": boardIds,
        "boardId": boardIds.isNotEmpty ? boardIds.first : null,
        "board": boardNamesJoined,
        "board_name": boardNamesJoined,
        "boardName": boardNamesJoined,
        "board_label": boardNamesJoined,
        "board_names": boardNamesList,
        // Classes / Courses
        "class_id": classIds,
        "class_ids": classIdsStr,
        "classes": classIds,
        "classes_id": classIds,
        "classId": classIds.isNotEmpty ? classIds.first : null,
        "class": classNamesJoined,
        "class_name": classNamesJoined,
        "className": classNamesJoined,
        "class_names": classNamesList,
        "course_id": classIds,
        "course_ids": classIdsStr,
        "courses": classIds,
        "courseId": classIds.isNotEmpty ? classIds.first : null,
        "course": classNamesJoined,
        "course_name": classNamesJoined,
        "courseName": classNamesJoined,
        "course_names": classNamesList,
        // Subjects
        "subject_id": subjectIds,
        "subject_ids": subjectIdsStr,
        "subjects": subjectIds,
        "subjects_id": subjectIds,
        "subjectId": subjectIds.isNotEmpty ? subjectIds.first : null,
        "subject": subjectNamesJoined,
        "subject_name": subjectNamesJoined,
        "subjectName": subjectNamesJoined,
        "subjectname": subjectNamesJoined,
        "subject_names": subjectNamesList,
        "all_subjects": subjectNamesJoined,
        if (subjectIds.isNotEmpty) ...{
          "mostexperiensubjects_id": subjectIds.first,
          "most_experien_subjects_id": subjectIds.first,
          "most_experien_subject": subjectNamesJoined,
          "mostexperiensubject": subjectNamesJoined,
          "most_experien_subjects": subjectNamesJoined,
          "mostexperiensubjects": subjectNamesJoined,
        },
        "teaching_details": teachingDetailsPayload,
        "teaching_details_json": jsonEncode(teachingDetailsPayload),
        "teachingDetails": teachingDetailsPayload,
        "fb_link": _fbPageLinkCtrl.text.trim(),
        "facebook": _fbPageLinkCtrl.text.trim(),
        "insta_link": _instaLinkCtrl.text.trim(),
        "instagram": _instaLinkCtrl.text.trim(),
        "wh_link": _teleLinkCtrl.text.trim(),
        "whatsapp": _teleLinkCtrl.text.trim(),
        "tel_link": _teleLinkCtrl.text.trim(),
        "telegram": _teleLinkCtrl.text.trim(),
        "idType": apiIdType,
        "idtype": apiIdType,
        "id_type": apiIdType,
        "remark": remarkVal,
        "about": remarkVal,
        "bio": remarkVal,
        "description": remarkVal,
        // Ensure updated profile stays active and immediately visible on website
        "profile_status":
            (_p.tutorprofileData.value?.profileStatus == 1) ? 1 : 2,
        "status": 1,
        "is_verify": 1,
        "is_verified": 1,
        "verify": 1,
      };
      if (profileBase64 != null && profileBase64.isNotEmpty) {
        payload["profile_picture"] = profileBase64;
        payload["profile_image"] = profileBase64;
        payload["image"] = profileBase64;
        payload["photo"] = profileBase64;
        payload["avatar"] = profileBase64;
      } else if (storedPicture != null && storedPicture.isNotEmpty) {
        payload["profile_picture"] = storedPicture;
        payload["profile_image"] = storedPicture;
        payload["image"] = storedPicture;
        payload["photo"] = storedPicture;
        payload["avatar"] = storedPicture;
      }

      if (frontBase64 != null && frontBase64.isNotEmpty) {
        payload["frontid"] = frontBase64;
        payload["front_id"] = frontBase64;
        payload["id_card"] = frontBase64;
        payload["identity_card"] = frontBase64;
      } else if (storedFront != null && storedFront.isNotEmpty) {
        payload["frontid"] = storedFront;
        payload["front_id"] = storedFront;
        payload["id_card"] = storedFront;
        payload["identity_card"] = storedFront;
      }

      if (backBase64 != null && backBase64.isNotEmpty) {
        payload["backid"] = backBase64;
        payload["frontback"] = backBase64;
        payload["back_id"] = backBase64;
        payload["id_back"] = backBase64;
      } else if (storedBack != null && storedBack.isNotEmpty) {
        payload["backid"] = storedBack;
        payload["frontback"] = storedBack;
        payload["back_id"] = storedBack;
        payload["id_back"] = storedBack;
      }

      final ok = await _p.updateTutorProfile(payload);
      // The controller already shows the server's success/failure message.
      if (ok == true) {
        if (newName.isNotEmpty) {
          await StorageService.saveUserName(newName);
        }
        if ((modeVal ?? '').isNotEmpty) {
          await StorageService.saveTeachingMode(modeVal!);
        }
        if (apiIdType.isNotEmpty) {
          await StorageService.saveIdType(apiIdType);
        }
        await StorageService.saveTeachingDetails(teachingDetailsPayload);
        await StorageService.saveKnownMetaNames(
          boards: _knownBoardNames,
          classes: _knownClassNames,
          subjects: _knownSubjectNames,
        );

        final finalStatus =
            (_p.tutorprofileData.value?.profileStatus == 1) ? 1 : 2;
        await StorageService.saveIsProfileStatus(finalStatus);
        _p.tutorprofileData.value =
            _p.tutorprofileData.value?.copyWith(profileStatus: finalStatus);

        // Auto-refresh profile data from server so app and website reflect changes instantly
        await _p.fetchProfileForTutor();

        if (!mounted) return;
        Get.snackbar(
          'Success',
          'Profile updated successfully',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green,
          colorText: Colors.white,
        );

        if (Navigator.canPop(context)) {
          Navigator.pop(context);
        } else {
          Get.offAll(() => const TutorDashboard());
        }
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to update profile: $e',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.redAccent,
          colorText: Colors.white);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showImagePreview(BuildContext context,
      {required String title, ImageProvider? imageProvider}) {
    if (imageProvider == null) return;
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 20,
                  ),
                ],
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: InteractiveViewer(
                      child: Image(
                        image: imageProvider,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.black87),
                onPressed: () => Navigator.pop(ctx),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<String> _publicProfileUrl() async {
    // Return a deep link / app link for sharing within the mobile app
    return 'https://play.google.com/store/apps/details?id=pro.urbantutors.app';
  }

  Future<void> _shareProfile() async {
    // Generate the app deep link for the tutor profile
    final appLink = await _publicProfileUrl();

    // Gather basic info from the form controllers
    final name =
        _nameCtrl.text.trim().isEmpty ? 'Tutor' : _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final location = _localityCtrl.text.trim();
    final experience = _expCtrl.text.trim();
    final qualification = _qualificationCtrl.text.trim();
    final fb = _fbPageLinkCtrl.text.trim();
    final insta = _instaLinkCtrl.text.trim();
    final whatsapp = _teleLinkCtrl.text.trim();
    final zipcode = _zipcodeCtrl.text.trim();

    // Fee range
    final feeMin = selectedFeeMin != null ? selectedFeeMin.toString() : '-';
    final feeMax = selectedFeeMax != null ? selectedFeeMax.toString() : '-';

    // Mode (Online/Offline/Any)
    final mode = modeVal ?? 'Online';

    // Boards, Classes, Subjects labels (using helper _labelsFor if available)
    String boards = '';
    String classes = '';
    String subjects = '';
    try {
      boards = _labelsFor(_selBoardIds, _boardOptions()).join(', ');
      classes = _labelsFor(_selClassIds, _classOptions()).join(', ');
      subjects = _labelsFor(_selSubjectIds, _subjectOptions()).join(', ');
    } catch (_) {}

    // Build the share message without the website URL, using the app link instead
    final details = StringBuffer();
    details.writeln(
        'Download the app and check out $name\'s profile on Urban Tutors:');
    details.writeln(appLink);
    details.writeln('');
    details.writeln('👤 Name: $name');
    if (email.isNotEmpty) details.writeln('📧 Email: $email');
    if (location.isNotEmpty) details.writeln('📍 Location: $location');
    if (zipcode.isNotEmpty) details.writeln('🏷️ Zipcode: $zipcode');
    if (experience.isNotEmpty) {
      details.writeln('⏳ Experience: $experience years');
    }
    if (qualification.isNotEmpty) {
      details.writeln('🎓 Qualification: $qualification');
    }
    details.writeln('💼 Mode: $mode');
    details.writeln('💰 Fee: ₹$feeMin - ₹$feeMax');
    if (boards.isNotEmpty) details.writeln('📚 Boards: $boards');
    if (classes.isNotEmpty) details.writeln('🏫 Classes: $classes');
    if (subjects.isNotEmpty) details.writeln('📖 Subjects: $subjects');
    if (fb.isNotEmpty) details.writeln('🔗 Facebook: $fb');
    if (insta.isNotEmpty) details.writeln('📸 Instagram: $insta');
    if (whatsapp.isNotEmpty) details.writeln('💬 WhatsApp/Telegram: $whatsapp');

    await SharePlus.instance
        .share(ShareParams(text: details.toString(), subject: 'Tutor Profile'));
  }
}
