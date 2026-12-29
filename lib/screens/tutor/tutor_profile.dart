import 'package:urbantutorsapp/utils/notify.dart';
import 'package:urbantutorsapp/widgets/locality_field.dart';
import 'package:urbantutorsapp/utils/email_utils.dart';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:urbantutorsapp/models/profile_modals/tutor_response_modal.dart';
import 'package:urbantutorsapp/utils/current_place.dart';

import 'package:urbantutorsapp/controllers/profile_update_controller.dart';
import 'package:urbantutorsapp/screens/controllers/masterdata_controller.dart';
import 'package:urbantutorsapp/screens/controllers/lead_meta_controller.dart';
import 'package:urbantutorsapp/screens/controllers/location_controller.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';
import 'package:urbantutorsapp/utils/teaching_catalog.dart';
import 'package:urbantutorsapp/screens/tutor/tutor_dashboard.dart';

part 'tutor_profile_state.dart';
part 'tutor_profile_actions.dart';
part 'tutor_profile_sections.dart';

class TutorProfile extends StatefulWidget {
  const TutorProfile({super.key});

  @override
  State<TutorProfile> createState() => _TutorProfileState();
}

class _TutorProfileState extends _TutorProfileSections {
  @override
  Widget build(BuildContext context) {
    return Obx(() => FormPage(
          title: 'Edit profile',
          formKey: _formKey,
          loading: _p.isLoading.value && _p.tutorprofileData.value == null,
          busy: _saving,
          action: 'Save changes',
          onAction: _save,
          actions: [
            IconButton(
                tooltip: 'Share profile',
                onPressed: _shareProfile,
                icon: const Icon(Icons.share_outlined)),
          ],
          children: [
            PhotoField(
                image: _avatarProvider(),
                name: _nameCtrl.text,
                onTap: _showPickerOptions),
            const SizedBox(height: 16),
            FormSection('About you', children: [
              AppField('Full name', _nameCtrl),
              AppField('Email', _emailCtrl,
                  hint: 'name@example.com',
                  keyboard: TextInputType.emailAddress,
                  validator: validateEmail),
              AppField('Qualification', _qualificationCtrl,
                  hint: 'B.Ed, M.Sc, PhD', optional: true),
              AppField('Years of experience', _expCtrl,
                  keyboard: TextInputType.number, digits: 2, optional: true),
            ]),
            FormSection('What you teach', children: [
              MultiSelectField('Boards',
                  names: _labelsFor(_selBoardIds, _boardOptions(),
                      fallbackNames: _knownBoardNames),
                  onTap: _pickBoards),
              MultiSelectField('Classes',
                  names: _labelsFor(_selClassIds, _classOptions(),
                      fallbackNames: _knownClassNames),
                  busy: _leadMeta.isFetchingClasses.value,
                  onTap: _pickClasses),
              MultiSelectField('Subjects',
                  names: _labelsFor(_selSubjectIds, _subjectOptions(),
                      fallbackNames: _knownSubjectNames),
                  busy: _loadingSubjects,
                  onTap: _pickSubjects),
              AppChoice('Teaching mode',
                  value: modeVal,
                  options: _TutorProfileBase._modes,
                  onChanged: (v) => setState(() => modeVal = v)),
              _feeRow(),
            ]),
            FormSection('Address', children: [
              LocalityField(
                controller: _localityCtrl,
                location: _loc,
                decoration: (suffix) =>
                    InputDecoration(labelText: 'Locality', suffixIcon: suffix),
              ),
              AppField('Pincode', _zipcodeCtrl,
                  keyboard: TextInputType.number,
                  digits: 6,
                  validator: validatePincode),
              UseLocationButton(
                  busy: _locating, onPressed: _getCurrentLocation),
            ]),
            FormSection('Social pages', children: [
              AppField('Facebook', _fbPageLinkCtrl,
                  keyboard: TextInputType.url, optional: true),
              AppField('Instagram', _instaLinkCtrl,
                  keyboard: TextInputType.url, optional: true),
              AppField('WhatsApp or Telegram', _teleLinkCtrl,
                  keyboard: TextInputType.url, optional: true),
            ]),
          ],
        ));
  }
}
