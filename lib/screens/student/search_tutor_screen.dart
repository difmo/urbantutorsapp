import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:urbantutorsapp/controllers/lead_create_controller.dart';
import 'package:urbantutorsapp/models/lead_create_model_request.dart';
import 'package:urbantutorsapp/screens/controllers/lead_meta_controller.dart';
import 'package:urbantutorsapp/screens/controllers/location_controller.dart';
import 'package:urbantutorsapp/screens/controllers/masterdata_controller.dart';
import 'package:urbantutorsapp/services/api_exception.dart';
import 'package:urbantutorsapp/utils/current_place.dart';
import 'package:urbantutorsapp/utils/notify.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';
import 'package:urbantutorsapp/widgets/locality_field.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

part 'search_tutor_screen_state.dart';

/// A student describes the tutor they need; matching tutors then contact them.
class SearchTutorScreen extends StatefulWidget {
  const SearchTutorScreen({super.key});

  @override
  State<SearchTutorScreen> createState() => _SearchTutorScreenState();
}

class _SearchTutorScreenState extends _SearchTutorScreenBase {
  @override
  Widget build(BuildContext context) {
    if (hasActiveLead) {
      return Scaffold(
        appBar: const PageBar('Find a tutor'),
        body: MessageView(
          icon: Icons.mark_email_read_outlined,
          title: 'Your request is with our tutors',
          message: 'They will contact you soon on the number you signed up '
              'with. You can keep using the app in the meantime.',
          action: 'Back to home',
          onAction: () => Navigator.maybePop(context),
        ),
      );
    }
    final text = Theme.of(context).textTheme;
    return FormPage(
      title: 'Find a tutor',
      formKey: _formKey,
      loading: _loadingUserMeta,
      busy: _submitting,
      action: 'Send request',
      onAction: _onGetOtp,
      children: [
        Text('Tell us what you need. Matching tutors will contact you.',
            style: text.bodyLarge!.copyWith(color: AppColors.textMuted)),
        const SizedBox(height: 24),
        FormSection('What do you want to learn?', children: [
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
                  for (final s in _lead.subjects)
                    if (s.subjectName.isNotEmpty) s.subjectId: s.subjectName
                },
                onChanged: (v) => setState(() => subjectId = v),
              )),
        ]),
        FormSection('Where and how?', children: [
          AppChoice('Teaching mode',
              value: modeVal,
              options: _SearchTutorScreenBase._modes,
              onChanged: (v) => setState(() => modeVal = v)),
          LocalityField(
            controller: localityCtrl,
            location: _loc,
            decoration: (suffix) =>
                InputDecoration(labelText: 'Locality', suffixIcon: suffix),
            validator: (v) =>
                (v ?? '').trim().isEmpty ? 'Please enter your locality' : null,
          ),
          AppField(
            'Pincode',
            _zipcodeCtrl,
            keyboard: TextInputType.number,
            digits: 6,
            optional: true,
            validator: (v) => (v ?? '').isEmpty ? null : validatePincode(v),
          ),
          UseLocationButton(busy: _locating, onPressed: _getCurrentLocation),
        ]),
        FormSection('What can you pay?', children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(Fmt.rupees(_fee.round()), style: text.headlineSmall),
              const SizedBox(width: 6),
              Text('per hour', style: text.bodyMedium),
            ],
          ),
          Slider(
            value: _fee,
            min: 200,
            max: 3000,
            divisions: 56,
            label: Fmt.rupees(_fee.round()),
            semanticFormatterCallback: (v) => '${v.round()} rupees per hour',
            onChanged: (v) => setState(() => _fee = v),
          ),
        ]),
      ],
    );
  }
}
