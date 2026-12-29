import 'package:urbantutorsapp/utils/notify.dart';
import 'package:urbantutorsapp/widgets/locality_field.dart';
import 'package:urbantutorsapp/utils/email_utils.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:urbantutorsapp/utils/current_place.dart';

import 'package:urbantutorsapp/controllers/profile_update_controller.dart';
import 'package:urbantutorsapp/models/profile_modals/tutor_response_modal.dart';
import 'package:urbantutorsapp/screens/controllers/lead_meta_controller.dart';
import 'package:urbantutorsapp/screens/controllers/location_controller.dart';
import 'package:urbantutorsapp/screens/controllers/masterdata_controller.dart';
import 'package:urbantutorsapp/screens/tutor/teacher_pending_screen.dart';
import 'package:urbantutorsapp/screens/tutor/tutor_dashboard.dart';
import 'package:urbantutorsapp/screens/welcome/welcome_screen.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';
import 'package:urbantutorsapp/utils/app_log.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';
import 'package:urbantutorsapp/utils/teaching_catalog.dart';

part 'tutor_profile_form_state.dart';
part 'tutor_profile_form_actions.dart';
part 'tutor_profile_form_teaching_sections.dart';

class TutorProfileFormScreen extends StatefulWidget {
  const TutorProfileFormScreen({super.key});
  @override
  State<TutorProfileFormScreen> createState() => _TutorProfileFormScreenState();
}

class _TutorProfileFormScreenState
    extends _TutorProfileFormScreenTeachingSections {
  @override
  Widget build(BuildContext context) {
    ImageProvider? image(XFile? picked, String? saved) => picked != null
        ? FileImage(File(picked.path))
        : (saved ?? '').isEmpty
            ? null
            : NetworkImage(saved!);
    return FormPage(
      title: 'Set up your profile',
      formKey: _formKey,
      busy: _overlayLoading,
      action: 'Submit for verification',
      onAction: onSavePressed,
      children: [
        PhotoField(
            image: image(_profileImage, _profileImageUrl),
            name: nameController.text,
            onTap: () => _showPickerOptions('profile'),
            error: _profileImageError ? 'Please add your photo' : null),
        const SizedBox(height: 16),
        FormSection('About you', children: [
          AppField('Full name', nameController),
          AppField('Email', emailController,
              hint: 'name@example.com',
              keyboard: TextInputType.emailAddress,
              validator: validateEmail),
          AppField('Qualification', _qualificationCtrl,
              hint: 'B.Ed, M.Sc, PhD'),
          AppSelect<String>('Experience',
              value: selectedIdExperienceInYears,
              options: {
                'Fresher': 'Fresher',
                '1': '1 year',
                for (var y = 2; y <= 10; y++) '$y': '$y years',
                '10+': 'More than 10 years',
              },
              validator: (v) =>
                  v == null ? 'Please choose your experience' : null,
              onChanged: (v) =>
                  setState(() => selectedIdExperienceInYears = v)),
        ]),
        FormSection('What you teach', children: [
          MultiSelectField('Boards',
              names: _labelsFor(_selBoardIds, _boardOptions,
                  fallbackNames: _knownBoardNames),
              error: _boardError ? 'Choose at least one board' : null,
              onTap: _pickBoards),
          MultiSelectField('Classes',
              names: _labelsFor(_selClassIds, _classOptions(),
                  fallbackNames: _knownClassNames),
              busy: _leadMeta.isFetchingClasses.value,
              error: _classError ? 'Choose at least one class' : null,
              onTap: _pickClasses),
          MultiSelectField('Subjects',
              names: _labelsFor(_selSubjectIds, _subjectOptions(),
                  fallbackNames: _knownSubjectNames),
              busy: _loadingSubjects,
              error: _subjectError ? 'Choose at least one subject' : null,
              onTap: _pickSubjects),
          AppChoice('Teaching mode',
              value: selectedIdMode,
              options: _TutorProfileFormScreenBase._modes,
              onChanged: (v) => setState(() => selectedIdMode = v)),
          _feeRow(),
        ]),
        FormSection('Address', children: [
          LocalityField(
            controller: localityController,
            location: _loc,
            decoration: (suffix) =>
                InputDecoration(labelText: 'Locality', suffixIcon: suffix),
          ),
          AppField('Pincode', pinCodeController,
              keyboard: TextInputType.number,
              digits: 6,
              validator: validatePincode),
          UseLocationButton(busy: _locating, onPressed: _getCurrentLocation),
        ]),
        FormSection('Identity proof',
            note: 'Our team uses this to verify you.',
            children: [
              AppSelect<String>('ID type',
                  value: selectedIdType,
                  options: sameLabels(const ['Aadhar', 'Voter ID', 'Passport']),
                  onChanged: (v) => setState(() => selectedIdType = v)),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: IdPhotoField('Front side',
                        image: image(_frontIdImage, _frontIdUrl),
                        onTap: () => _showPickerOptions('front'),
                        error: _frontIdError ? 'Add the front side' : null),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: IdPhotoField('Back side',
                        image: image(_backIdImage, _backIdUrl),
                        onTap: () => _showPickerOptions('back'),
                        error: _backIdError ? 'Add the back side' : null),
                  ),
                ],
              ),
            ]),
      ],
    );
  }
}
