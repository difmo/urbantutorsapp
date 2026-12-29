// student_profile_screen.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:urbantutorsapp/utils/notify.dart';
import 'package:urbantutorsapp/widgets/locality_field.dart';
import 'package:urbantutorsapp/utils/current_place.dart';
import 'package:urbantutorsapp/controllers/profile_update_controller.dart';
import 'package:urbantutorsapp/screens/controllers/masterdata_controller.dart';
import 'package:urbantutorsapp/screens/controllers/lead_meta_controller.dart';
import 'package:urbantutorsapp/screens/controllers/location_controller.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';

part 'student_profile_screen_state.dart';

class StudentProfileScreen extends StatefulWidget {
  const StudentProfileScreen({super.key});

  @override
  State<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends _StudentProfileScreenBase {
  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final profile = _p.studentprofileData.value;
      return FormPage(
        title: 'Edit profile',
        formKey: _formKey,
        loading: _p.isLoading.value && profile == null,
        busy: _saving,
        action: 'Save changes',
        onAction: _save,
        children: [
          PhotoField(
              image: _avatarProvider(),
              name: _nameCtrl.text,
              onTap: _showPickerOptions),
          const SizedBox(height: 16),
          FormSection('About you', children: [
            AppField('Full name', _nameCtrl),
            AppField.phone('Mobile number', _mobileCtrl),
          ]),
          FormSection('School', children: [
            Obx(() {
              final boards = _master.masterData.value?.data.boardLead ?? [];
              return AppSelect<int>(
                'Board',
                value: _boardId,
                options: {for (final b in boards) b.boardId: b.boardLabel},
                onChanged: (v) {
                  setState(() {
                    _boardId = v;
                    _classId = null;
                  });
                  if (v != null) _leadMeta.loadClasses(v);
                },
              );
            }),
            Obx(() => AppSelect<int>(
                  'Class',
                  value: _classId,
                  busy: _leadMeta.isFetchingClasses.value,
                  waitingFor: _boardId == null ? 'a board' : null,
                  options: {
                    for (final c in _leadMeta.classes) c.classId: c.className
                  },
                  onChanged: (v) => setState(() => _classId = v),
                )),
          ]),
          FormSection('Address', children: [
            LocalityField(
              controller: _localityCtrl,
              location: _loc,
              decoration: (suffix) =>
                  InputDecoration(labelText: 'Locality', suffixIcon: suffix),
              validator: (v) => (v ?? '').trim().isEmpty
                  ? 'Please enter your locality'
                  : null,
            ),
            AppField('Pincode', pinCodeController,
                keyboard: TextInputType.number,
                digits: 6,
                validator: validatePincode),
            UseLocationButton(busy: _locating, onPressed: _getCurrentLocation),
          ]),
        ],
      );
    });
  }
}
