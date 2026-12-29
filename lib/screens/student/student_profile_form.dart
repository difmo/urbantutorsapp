import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:urbantutorsapp/utils/notify.dart';
import 'package:urbantutorsapp/widgets/locality_field.dart';
import 'package:urbantutorsapp/controllers/profile_update_controller.dart';
import 'package:urbantutorsapp/models/profile_modals/student_profile_request_modal.dart';
import 'package:urbantutorsapp/screens/controllers/lead_meta_controller.dart'
    show LeadMetaController;
import 'package:urbantutorsapp/screens/controllers/location_controller.dart';
import 'package:urbantutorsapp/screens/controllers/masterdata_controller.dart';

import 'package:urbantutorsapp/utils/app_log.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';

class StudentProfileFormScreen extends StatefulWidget {
  const StudentProfileFormScreen({super.key});

  @override
  State<StudentProfileFormScreen> createState() =>
      _StudentProfileFormScreenState();
}

class _StudentProfileFormScreenState extends State<StudentProfileFormScreen> {
  final _formKey = GlobalKey<FormState>();

  /// The account being set up. Shown only: this form doesn't save them.
  String get _name {
    final saved = profileUpdateController.studentprofileData.value?.studentName;
    return pickName([saved, StorageService.cachedUserName], fallback: '');
  }

  String get _mobile {
    final m = profileUpdateController.studentprofileData.value?.mobile ?? '';
    return m == '0000000000' ? '' : m;
  }

  final TextEditingController localityController = TextEditingController();
  final TextEditingController remarkController = TextEditingController();
  final TextEditingController priceController = TextEditingController();
  final LocationController _locationController = Get.find<LocationController>();

  // IDs kept as int? for API
  int? selectedBoardId;
  int? selectedClassId;
  int? selectedSubjectId;

  String? selectedState;
  String? selectedIdType;

  final ImagePicker _picker = ImagePicker();
  XFile? _profileImage;
  XFile? _frontIdImage;
  XFile? _backIdImage;

  // Controllers
  final ProfileUpdateController profileUpdateController =
      Get.put(ProfileUpdateController());
  final MasterDataController _masterDataController =
      Get.put(MasterDataController());
  final LeadMetaController _leadMetaController = Get.put(LeadMetaController());
  String? userId;

  bool _overlayLoading = false;

  @override
  void dispose() {
    for (final w in _workers) {
      w.dispose();
    }
    localityController.dispose();
    remarkController.dispose();
    priceController.dispose();
    super.dispose();
  }

  final List<Worker> _workers = [];

  @override
  void initState() {
    super.initState();
    _workers.add(ever(profileUpdateController.studentprofileData, (student) {
      AppLog.i('[UI] studentprofileData changed');
      if (student != null) {
        priceController.text = student.price?.toString() ?? '';
        localityController.text = student.location ?? '';
        remarkController.text = student.remark ?? '';

        setState(() {
          selectedBoardId = student.boardId;
          selectedClassId = student.courseId;
          selectedSubjectId = student.subjectId;
          selectedState = student.state;
          final rawId = (student.idType ?? '').trim();
          if (rawId.toLowerCase() == 'voterid' ||
              rawId.toLowerCase() == 'voter id' ||
              rawId.toLowerCase() == 'voter') {
            selectedIdType = 'Voter ID';
          } else {
            selectedIdType = const ["Aadhar", "PAN", "Voter ID"].contains(rawId)
                ? rawId
                : null;
          }
        });

        // Trigger cascade loads
        if (selectedBoardId != null) {
          _leadMetaController.loadClasses(selectedBoardId!);
          if (selectedClassId != null) {
            _leadMetaController.loadSubjects(
                classId: selectedClassId!, boardId: selectedBoardId!);
          }
        }
      }
    }));

    _workers.add(ever(profileUpdateController.masterData, (masterData) {
      AppLog.i('[UI] masterData changed');
      if (masterData != null) {
        // Update any relevant fields in the UI with masterData
      }
      setState(() {});
    }));

// Also log when master data flips loading:
    _workers.add(ever(_masterDataController.masterData, (val) {
      final boards = val?.data.boardLead ?? [];
      AppLog.i('[UI] Board list: ${boards.map((b) => b.boardLabel).toList()}');
    }));

// Optional: log when master data object itself updates
    _workers.add(ever(_masterDataController.masterData, (val) {
      final n = val?.data.boardLead.length ?? 0;
      AppLog.i('[UI] masterData updated, boards=$n');
    }));
    _masterDataController.fetchMasterData();
    profileUpdateController
        .fetchProfileForStudent(); // TODO: replace with actual logged-in user id

    // Log changes to lead meta controller states
    _workers.add(ever(_leadMetaController.isFetchingClasses, (val) {
      AppLog.i('[UI] isFetchingClasses=$val');
      setState(() {}); // to refresh UI loading indicators
    }));
    _workers.add(ever(_leadMetaController.isFetchingSubjects, (val) {
      AppLog.i('[UI] isFetchingSubjects=$val');
      setState(() {}); // to refresh UI loading indicators
    }));
  }

  Future<void> _pickImage(ImageSource source, String type) async {
    final picked = await _picker.pickImage(
      source: source,
      // ID photos are sent as base64 text; keep them small enough for the
      // server's upload limits.
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 70,
    );
    if (picked != null) {
      setState(() {
        if (type == "profile") _profileImage = picked;
        if (type == "front") _frontIdImage = picked;
        if (type == "back") _backIdImage = picked;
      });
    }
    if (mounted) Navigator.pop(context);
  }

  void _showPickerOptions(String type) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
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
          ],
        ),
      ),
    );
  }

  Future<String?> _fileToBase64(XFile? file) async {
    if (file == null) return null;
    final bytes = await File(file.path).readAsBytes();
    return "data:image/${file.path.split('.').last};base64,${base64Encode(bytes)}";
  }

  Future<void> onSavePressed() async {
    if (!_formKey.currentState!.validate()) return;
    String? userIdd = await StorageService.getUserId();
    // Basic guard
    if (selectedBoardId == null) {
      notify('Missing info', 'Please select a Board');
      return;
    }
    if (selectedClassId == null) {
      notify('Missing info', 'Please select a Class');
      return;
    }
    if (!_leadMetaController.subjects
        .any((s) => s.subjectId == selectedSubjectId)) {
      notify('Missing info', 'Please select a Subject');
      return;
    }

    final userId = int.tryParse(userIdd ?? '');
    if (userId == null) {
      notify('Please log in again', 'We could not find your account.');
      return;
    }

    setState(() => _overlayLoading = true);
    try {
      final profileBase64 = await _fileToBase64(_profileImage) ?? '';
      final frontBase64 = await _fileToBase64(_frontIdImage) ?? '';
      final backBase64 = await _fileToBase64(_backIdImage) ?? '';

      final request = StudentProfileUpdateRequest(
        userId: userId,
        boardId: selectedBoardId!,
        courseId: selectedClassId!, // mapping "Class" -> courseId
        subjectId: selectedSubjectId!,
        price: (double.tryParse(priceController.text.trim()) ?? 300.0)
            .clamp(300.0, double.infinity),
        location: localityController.text.trim(),
        state: selectedState ?? "",
        idType: (selectedIdType == 'Voter ID' ||
                selectedIdType?.toLowerCase() == 'voter id')
            ? 'VoterID'
            : (selectedIdType ?? ""),
        remark: remarkController.text.trim(),
        profilePicture: profileBase64,
        frontId: frontBase64,
        frontBack: backBase64,
      );

      await profileUpdateController.updateProfileForStudent(request);
    } catch (e) {
      notify('Error', e.toString());
    } finally {
      if (mounted) setState(() => _overlayLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ImageProvider? file(XFile? f) => f == null ? null : FileImage(File(f.path));
    return FormPage(
      title: 'Set up your profile',
      formKey: _formKey,
      busy: _overlayLoading,
      action: 'Save profile',
      onAction: onSavePressed,
      children: [
        PhotoField(
            image: file(_profileImage),
            name: _name,
            onTap: () => _showPickerOptions('profile')),
        Text(Fmt.title(_name),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium),
        Text(_mobile,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 24),
        FormSection('What are you studying?', children: [
          Obx(() => AppSelect<int>(
                'Board',
                value: selectedBoardId,
                options: {
                  for (final b in _masterDataController
                          .masterData.value?.data.boardLead ??
                      [])
                    b.boardId: '${b.boardLabel}'
                },
                onChanged: (v) {
                  setState(() {
                    selectedBoardId = v;
                    selectedClassId = null;
                    selectedSubjectId = null;
                  });
                  if (v != null) _leadMetaController.loadClasses(v);
                },
              )),
          Obx(() => AppSelect<int>(
                'Class',
                value: selectedClassId,
                busy: _leadMetaController.isFetchingClasses.value,
                waitingFor: selectedBoardId == null ? 'a board' : null,
                options: {
                  for (final c in _leadMetaController.classes)
                    c.classId: c.className
                },
                onChanged: (v) {
                  setState(() {
                    selectedClassId = v;
                    selectedSubjectId = null;
                  });
                  if (v != null) {
                    _leadMetaController.loadSubjects(
                        classId: v, boardId: selectedBoardId!);
                  }
                },
              )),
          Obx(() => AppSelect<int>(
                'Subject',
                value: selectedSubjectId,
                busy: _leadMetaController.isFetchingSubjects.value,
                waitingFor: selectedClassId == null ? 'a class' : null,
                options: {
                  for (final s in _leadMetaController.subjects)
                    s.subjectId: s.subjectName
                },
                onChanged: (v) => setState(() => selectedSubjectId = v),
              )),
          AppField(
            'Budget per hour',
            priceController,
            prefix: '₹ ',
            helper: 'At least ₹300',
            keyboard: TextInputType.number,
            digits: 5,
            optional: true,
            validator: (v) {
              final n = int.tryParse((v ?? '').trim());
              return (v ?? '').isEmpty || (n != null && n >= 300)
                  ? null
                  : 'Enter ₹300 or more';
            },
          ),
        ]),
        FormSection('Address', children: [
          LocalityField(
            controller: localityController,
            location: _locationController,
            decoration: (suffix) =>
                InputDecoration(labelText: 'Locality', suffixIcon: suffix),
          ),
          AppSelect<String>('State',
              value: selectedState,
              optional: true,
              options: sameLabels(indianStates),
              onChanged: (v) => setState(() => selectedState = v)),
        ]),
        FormSection('Identity proof', children: [
          AppSelect<String>('ID type',
              value: selectedIdType,
              optional: true,
              options: sameLabels(const ['Aadhar', 'PAN', 'Voter ID']),
              onChanged: (v) => setState(() => selectedIdType = v)),
          Row(
            children: [
              Expanded(
                  child: IdPhotoField('Front side',
                      image: file(_frontIdImage),
                      onTap: () => _showPickerOptions('front'))),
              const SizedBox(width: 12),
              Expanded(
                  child: IdPhotoField('Back side',
                      image: file(_backIdImage),
                      onTap: () => _showPickerOptions('back'))),
            ],
          ),
          AppField('Remarks', remarkController,
              lines: 3, optional: true, capitals: TextCapitalization.sentences),
        ]),
      ],
    );
  }
}
