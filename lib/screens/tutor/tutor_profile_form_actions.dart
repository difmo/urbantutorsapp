part of 'tutor_profile_form.dart';

abstract class _TutorProfileFormScreenActions
    extends _TutorProfileFormScreenBase {
  // === Helpers ===
  Future<void> _pickImage(ImageSource source, String type) async {
    final picked = await _picker.pickImage(
      source: source,
      // ID photos are sent as base64 text; keep them small enough for the
      // server's upload limits.
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 70,
    );
    if (!mounted) return;
    if (picked != null) {
      setState(() {
        if (type == "profile") {
          _profileImage = picked;
          _profileImageError = false;
        }
        if (type == "front") {
          _frontIdImage = picked;
          _frontIdError = false;
        }
        if (type == "back") {
          _backIdImage = picked;
          _backIdError = false;
        }
      });
    }
    if (mounted && Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  void _showPickerOptions(String type) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text("Camera"),
              onTap: () => _pickImage(ImageSource.camera, type),
            ),
            ListTile(
              leading: const Icon(Icons.photo),
              title: const Text("Gallery"),
              onTap: () => _pickImage(ImageSource.gallery, type),
            ),
            if ((type == "front" &&
                    (_frontIdImage != null ||
                        (_frontIdUrl != null && _frontIdUrl!.isNotEmpty))) ||
                (type == "back" &&
                    (_backIdImage != null ||
                        (_backIdUrl != null && _backIdUrl!.isNotEmpty))) ||
                (type == "profile" &&
                    (_profileImage != null ||
                        (_profileImageUrl != null &&
                            _profileImageUrl!.isNotEmpty))))
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text("Remove"),
                onTap: () {
                  setState(() {
                    if (type == "front") {
                      _frontIdImage = null;
                      _frontIdUrl = null;
                    }
                    if (type == "back") {
                      _backIdImage = null;
                      _backIdUrl = null;
                    }
                    if (type == "profile") {
                      _profileImage = null;
                      _profileImageUrl = null;
                    }
                  });
                  Navigator.pop(ctx);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<String?> _fileToBase64(XFile? file) async {
    if (file == null) return null;
    final bytes = await File(file.path).readAsBytes();
    final ext = file.path.split('.').last.toLowerCase();
    return "data:image/$ext;base64,${base64Encode(bytes)}";
    // If your backend needs raw base64 only, return base64Encode(bytes)
  }

  void _refreshTutorProfile() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const TeacherPendingScreen()),
      (route) => false,
    );
    _p.fetchProfileForTutor();
  }

  Future<void> onSavePressed() async {
    // Reset image/multi-select error flags before validating
    setState(() {
      _boardError = false;
      _classError = false;
      _subjectError = false;
      _frontIdError = false;
      _backIdError = false;
    });

    // Validate form fields
    final formValid = _formKey.currentState?.validate() ?? false;

    // Validate multi-selects
    final hasBoard = _selBoardIds.isNotEmpty;
    final hasClass = _selClassIds.isNotEmpty;
    final hasSubject = _selSubjectIds.isNotEmpty;

    bool multiSelectsOk = true;
    if (!hasBoard) {
      _boardError = true;
      multiSelectsOk = false;
    }
    if (!hasClass) {
      _classError = true;
      multiSelectsOk = false;
    }
    if (!hasSubject) {
      _subjectError = true;
      multiSelectsOk = false;
    }

    // Validate profile image
    final profileImageOk = _profileImage != null ||
        (_profileImageUrl != null && _profileImageUrl!.isNotEmpty);
    if (!profileImageOk) _profileImageError = true;

    // Validate ID images
    final frontOk = _frontIdImage != null ||
        (_frontIdUrl != null && _frontIdUrl!.isNotEmpty);
    if (!frontOk) _frontIdError = true;

    final backOk =
        _backIdImage != null || (_backIdUrl != null && _backIdUrl!.isNotEmpty);
    if (!backOk) _backIdError = true;

    setState(() {}); // update UI for errors

    if (!formValid ||
        !multiSelectsOk ||
        !profileImageOk ||
        !frontOk ||
        !backOk) {
      Get.snackbar('Error', 'Please fill all required fields.',
          snackPosition: SnackPosition.BOTTOM);
      return;
    }

    setState(() => _overlayLoading = true);
    try {
      final uidStr = await StorageService.getUserId();
      final userId = int.tryParse('$uidStr') ?? 0;
      debugPrint('$userId');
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

      final effProfile = (profileBase64 != null && profileBase64.isNotEmpty)
          ? profileBase64
          : (storedPicture ?? '');
      final effFront = (frontBase64 != null && frontBase64.isNotEmpty)
          ? frontBase64
          : (storedFront ?? '');
      final effBack = (backBase64 != null && backBase64.isNotEmpty)
          ? backBase64
          : (storedBack ?? '');

      final boardIds = _uniqueInts(_selBoardIds);
      final classIds = _uniqueInts(_selClassIds);
      final subjectIds = _uniqueInts(_selSubjectIds);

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

      final existingDetails = [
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
            return (_knownBoardNames[b]?.isNotEmpty == true)
                ? _knownBoardNames[b]!
                : (_master.masterData.value?.data.boardLead
                        .firstWhereOrNull((e) => e.boardId == b)
                        ?.boardLabel ??
                    '');
          })
          .whereType<String>()
          .where((s) => s.isNotEmpty)
          .toList();

      final List<String> classNamesList = classIds
          .map((c) {
            return (_knownClassNames[c]?.isNotEmpty == true)
                ? _knownClassNames[c]!
                : (_leadMeta.classes
                        .firstWhereOrNull((e) => e.classId == c)
                        ?.className ??
                    '');
          })
          .whereType<String>()
          .where((s) => s.isNotEmpty)
          .toList();

      final List<String> subjectNamesList = subjectIds
          .map((s) {
            final name = (_knownSubjectNames[s]?.isNotEmpty == true)
                ? _knownSubjectNames[s]!
                : (_leadMeta.subjects
                        .firstWhereOrNull((e) => e.subjectId == s)
                        ?.subjectName ??
                    '');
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

        final bName = (_knownBoardNames[bId]?.isNotEmpty == true)
            ? _knownBoardNames[bId]!
            : (_master.masterData.value?.data.boardLead
                    .firstWhereOrNull((e) => e.boardId == bId)
                    ?.boardLabel ??
                '');
        final cName = (_knownClassNames[cId]?.isNotEmpty == true)
            ? _knownClassNames[cId]!
            : (_leadMeta.classes
                    .firstWhereOrNull((e) => e.classId == cId)
                    ?.className ??
                '');
        String sName = (sId != null && sId > 0)
            ? (_leadMeta.subjects
                    .firstWhereOrNull((e) => e.subjectId == sId)
                    ?.subjectName ??
                ((_knownSubjectNames[sId]?.isNotEmpty == true)
                    ? _knownSubjectNames[sId]!
                    : ''))
            : '';
        if (sName.contains(' (')) {
          sName = sName.split(' (').first.trim();
        }

        final Map<String, dynamic> item = {
          "user_id": uidStr,
          "teacher_id": uidStr,
          "tutor_id": uidStr,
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

      final newName = nameController.text.trim();
      final apiIdType = _toApiIdType(selectedIdType);

      final mobileNum = (_p.tutorprofileData.value?.mobile?.isNotEmpty == true)
          ? _p.tutorprofileData.value!.mobile!
          : (await StorageService.getUserPhoneNumber()) ?? '';
      final stateVal = (selectedState != null && selectedState!.isNotEmpty)
          ? selectedState!
          : ((_p.tutorprofileData.value?.state?.isNotEmpty == true)
              ? _p.tutorprofileData.value!.state!
              : 'Delhi');
      final remarkVal = (_p.tutorprofileData.value?.remark?.isNotEmpty == true)
          ? _p.tutorprofileData.value!.remark!
          : 'Certified Tutor';
      final expYears = _expToInt(selectedIdExperienceInYears);
      final isAlreadyVerified = _p.tutorprofileData.value?.profileStatus == 2;
      final targetProfileStatus = isAlreadyVerified ? 2 : 1;
      final targetVerifyStatus = isAlreadyVerified ? 1 : 0;

      final request = {
        "user_id": uidStr,
        "id": uidStr,
        "teacher_id": uidStr,
        "teacher_user_id": uidStr,
        "teacher_name": newName,
        "teacherName": newName,
        "name": newName,
        "full_name": newName,
        "fullName": newName,
        "user_name": newName,
        "userName": newName,
        "tutor_name": newName,
        "email": emailController.text.trim(),
        "mobile": mobileNum,
        "phone": mobileNum,
        "contact": mobileNum,
        "mobile_no": mobileNum,
        "location": localityController.text.trim(),
        "city": localityController.text.trim(),
        "address": localityController.text.trim(),
        "state": stateVal,
        "idType": apiIdType,
        "idtype": apiIdType,
        "id_type": apiIdType,
        "qualification": _qualificationCtrl.text.trim(),
        "highest_qualification": _qualificationCtrl.text.trim(),
        "education": _qualificationCtrl.text.trim(),
        "profile_picture": effProfile,
        "profile_image": effProfile,
        "image": effProfile,
        "photo": effProfile,
        "avatar": effProfile,
        "min_amount": selectedFeeMin ?? 0,
        "max_amount": selectedFeeMax ?? 0,
        "price": (selectedFeeMax ?? 0).toDouble(),
        "fee": (selectedFeeMax ?? 0).toDouble(),
        "fees": (selectedFeeMax ?? 0).toDouble(),
        "hourly_rate": (selectedFeeMax ?? 0).toDouble(),
        "mode": selectedIdMode,
        "teaching_mode": selectedIdMode,
        "teachingMode": selectedIdMode,
        "mode_of_teaching": selectedIdMode,
        "class_mode": selectedIdMode,
        "experience_years": expYears,
        "experience": expYears,
        "experience_year": expYears,
        "year_of_experience": expYears,
        "place_id": _placeId ?? "",
        "latitude": _latitude ?? "",
        "longitude": _longitude ?? "",
        "pincode": pinCodeController.text.trim(),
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
        "fb_link": _p.tutorprofileData.value?.fbLink ?? '',
        "facebook": _p.tutorprofileData.value?.fbLink ?? '',
        "insta_link": _p.tutorprofileData.value?.instaLink ?? '',
        "instagram": _p.tutorprofileData.value?.instaLink ?? '',
        "wh_link": _p.tutorprofileData.value?.whLink ?? '',
        "whatsapp": _p.tutorprofileData.value?.whLink ?? '',
        "tel_link": _p.tutorprofileData.value?.whLink ?? '',
        "telegram": _p.tutorprofileData.value?.whLink ?? '',
        "remark": remarkVal,
        "about": remarkVal,
        "bio": remarkVal,
        "description": remarkVal,

        // Ensure newly submitted profile goes into under-verification (status 1)
        "profile_status": targetProfileStatus,
        "status": 1,
        "is_verify": targetVerifyStatus,
        "is_verified": targetVerifyStatus,
        "verify": targetVerifyStatus,
        "frontid": effFront,
        "front_id": effFront,
        "id_card": effFront,
        "identity_card": effFront,
        "frontback": effBack,
        "backid": effBack,
        "back_id": effBack,
        "id_back": effBack,
      };

      final ss = await _p.updateTutorProfile(request);
      if (ss) {
        if (newName.isNotEmpty) {
          await StorageService.saveUserName(newName);
        }
        if ((selectedIdMode ?? '').isNotEmpty) {
          await StorageService.saveTeachingMode(selectedIdMode!);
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

        final finalStatus = targetProfileStatus;
        await StorageService.saveIsProfileStatus(finalStatus);
        _p.tutorprofileData.value =
            _p.tutorprofileData.value?.copyWith(profileStatus: finalStatus);

        // Auto-refresh profile data from server
        await _p.fetchProfileForTutor();
        _refreshTutorProfile();

        if (finalStatus == 1) {
          // Under verification flow: show popup dialog and navigate to TeacherPendingScreen
          if (mounted) {
            await _showUnderReviewDialog(context);
          }
          Get.offAll(() => const TeacherPendingScreen());
        } else {
          Get.snackbar(
            'Success',
            'Profile updated successfully',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.green,
            colorText: Colors.white,
          );

          if (!mounted) return;
          if (Navigator.canPop(context)) {
            Navigator.pop(context);
          } else {
            Get.offAll(() => const TutorDashboard());
          }
        }
      }
    } catch (e) {
      Get.snackbar('Error', e.toString());
    } finally {
      if (mounted) setState(() => _overlayLoading = false);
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

  Future<void> _showUnderReviewDialog(BuildContext context) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 24,
          vertical: 24,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.access_time_filled_rounded,
                size: 46,
                color: Colors.orange.shade700,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              "Your profile is under verification",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Kindly Wait...",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Colors.orange.shade800,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              "Our team will verify your account within 24 hours,\nthen you can start exploring all opportunities.",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade700,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Get.offAll(() => const TeacherPendingScreen());
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  "OK",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
