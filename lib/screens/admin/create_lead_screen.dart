import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:urbantutorsapp/utils/notify.dart';
import 'package:urbantutorsapp/widgets/locality_field.dart';
import 'package:urbantutorsapp/utils/current_place.dart';
import 'package:get/get.dart';

import 'package:urbantutorsapp/controllers/lead_create_controller.dart';
import 'package:urbantutorsapp/models/lead__model.dart';
import 'package:urbantutorsapp/screens/controllers/masterdata_controller.dart';
import 'package:urbantutorsapp/screens/controllers/lead_meta_controller.dart';
import 'package:urbantutorsapp/screens/controllers/location_controller.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';
import 'package:urbantutorsapp/models/lead_create_model_request.dart';
import 'package:urbantutorsapp/services/api_exception.dart';

part 'create_lead_screen_state.dart';
part 'create_lead_screen_widgets.dart';

class CreateLeadScreen extends StatefulWidget {
  final StudentLead? lead;
  final bool? repost; // <-- if not null, we're editing
  final bool? edit;
  const CreateLeadScreen({super.key, this.lead, this.repost, this.edit});

  @override
  State<CreateLeadScreen> createState() => _CreateLeadScreenState();
}

class _CreateLeadScreenState extends _CreateLeadScreenBase {
  @override
  Widget build(BuildContext context) {
    return FormPage(
      title: _isEditing
          ? 'Edit lead'
          : _isRepost
              ? 'Post again'
              : 'New lead',
      formKey: _formKey,
      busy: _submitting,
      action: _isEditing ? 'Save changes' : 'Post lead',
      onAction: _submitForm,
      children: [
        FormSection('Student', children: [
          AppField('Student or parent name', nameCtrl),
          AppField.phone('Mobile number', phoneCtrl),
        ]),
        FormSection('What they need', children: [
          Obx(() => AppSelect<int>(
                'Board',
                value: boardId,
                busy: _md.isLoading.value && _md.masterData.value == null,
                options: {
                  for (final b in _md.masterData.value?.data.boardLead ?? [])
                    b.boardId: '${b.boardLabel}'
                },
                onChanged: (v) {
                  setState(() {
                    boardId = v;
                    classId = null;
                    subjectId = null;
                  });
                  if (v != null) _lead.loadClasses(v);
                },
              )),
          Obx(() => AppSelect<int>(
                'Class',
                value: classId,
                busy: _lead.isFetchingClasses.value,
                waitingFor: boardId == null ? 'a board' : null,
                options: {
                  for (final c in _lead.classes) c.classId: c.className
                },
                onChanged: (v) {
                  setState(() {
                    classId = v;
                    subjectId = null;
                  });
                  if (v != null) {
                    _lead.loadSubjects(classId: v, boardId: boardId!);
                  }
                },
              )),
          Obx(() => AppSelect<int>(
                'Subject',
                value: subjectId,
                busy: _lead.isFetchingSubjects.value,
                waitingFor: classId == null ? 'a class' : null,
                options: {
                  for (final s in _lead.subjects) s.subjectId: s.subjectName
                },
                onChanged: (v) => setState(() => subjectId = v),
              )),
          AppChoice('Teaching mode',
              value: teachingMode,
              options: _CreateLeadScreenBase._modes,
              onChanged: (v) => setState(() => teachingMode = v)),
        ]),
        FormSection('Location', children: [
          LocalityField(
            controller: localityCtrl,
            location: _loc,
            decoration: (suffix) =>
                InputDecoration(labelText: 'Locality', suffixIcon: suffix),
            validator: (v) =>
                (v ?? '').trim().isEmpty ? 'Please enter the locality' : null,
          ),
          AppField('Pincode', _zipcodeCtrl,
              keyboard: TextInputType.number,
              digits: 6,
              validator: validatePincode),
          UseLocationButton(busy: _locating, onPressed: _getCurrentLocation),
        ]),
        FormSection('Fee and coins', children: [
          AppField('Fee per hour', feeCtrl,
              prefix: '₹ ', keyboard: TextInputType.number),
          AppField(
            'Coins to unlock this lead',
            coinsCtrl,
            helper: 'Tutors pay this, from 1 to 300 coins',
            keyboard: TextInputType.number,
            digits: 3,
            formatters: const [RangeIntFormatter(min: 1, max: 300)],
            validator: (v) {
              final n = int.tryParse((v ?? '').trim());
              return n == null || n < 1 || n > 300
                  ? 'Enter a number from 1 to 300'
                  : null;
            },
          ),
          AppChoice('How many tutors can take it?',
              value: maxHits ?? '1',
              options: _CreateLeadScreenBase._maxHitsList,
              onChanged: (v) => setState(() => maxHits = v)),
          AppField('Remarks', remarksCtrl,
              lines: 3, optional: true, capitals: TextCapitalization.sentences),
        ]),
      ],
    );
  }
}
