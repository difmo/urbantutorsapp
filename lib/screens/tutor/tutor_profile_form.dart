import 'package:urbantutorsapp/widgets/locality_field.dart';
import 'package:urbantutorsapp/utils/class_order.dart';
import 'package:urbantutorsapp/utils/form_check.dart';
import 'package:urbantutorsapp/utils/email_utils.dart';
// <keep your existing imports>
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:urbantutorsapp/utils/geo_helper.dart';

import 'package:urbantutorsapp/controllers/profile_update_controller.dart';
import 'package:urbantutorsapp/models/profile_modals/tutor_response_modal.dart';
import 'package:urbantutorsapp/screens/controllers/lead_meta_controller.dart';
import 'package:urbantutorsapp/screens/controllers/location_controller.dart';
import 'package:urbantutorsapp/screens/controllers/masterdata_controller.dart';
import 'package:urbantutorsapp/screens/tutor/teacher_pending_screen.dart';
import 'package:urbantutorsapp/screens/tutor/tutor_dashboard.dart';
import 'package:urbantutorsapp/screens/welcome/welcome_screen.dart';
import 'package:urbantutorsapp/theme/theme_constants.dart';
import 'package:urbantutorsapp/utils/app_log.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';
import 'package:urbantutorsapp/utils/teaching_catalog.dart';

part 'tutor_profile_form_state.dart';
part 'tutor_profile_form_actions.dart';
part 'tutor_profile_form_personal_sections.dart';
part 'tutor_profile_form_teaching_sections.dart';
part 'tutor_profile_form_widgets.dart';

class TutorProfileFormScreen extends StatefulWidget {
  const TutorProfileFormScreen({super.key});
  @override
  State<TutorProfileFormScreen> createState() => _TutorProfileFormScreenState();
}

class _TutorProfileFormScreenState
    extends _TutorProfileFormScreenTeachingSections {
  @override
  Widget build(BuildContext context) {
    final primary = AppColors.primaryColor;
    final accent = AppColors.accentColor;

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        toolbarHeight: 64,
        centerTitle: false,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [primary, accent],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        title: const Text(
          'Complete Your Profile',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                // Red messages clear as soon as the field is corrected.
                autovalidateMode: AutovalidateMode.onUserInteractionIfError,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Profile Image Section
                    _photoSection(context, primary, accent),
                    const SizedBox(height: 32),

                    // Basic Information Section
                    _SectionHeader(
                      icon: Icons.person_outline,
                      title: 'Basic Information',
                      primary: primary,
                    ),
                    const SizedBox(height: 16),
                    _nameField(primary),
                    const SizedBox(height: 16),

                    _emailField(primary),
                    const SizedBox(height: 24),

                    // Location Section
                    _SectionHeader(
                      icon: Icons.location_on_outlined,
                      title: 'Location Details',
                      primary: primary,
                    ),
                    const SizedBox(height: 16),

                    // Locality (Autocomplete fed by server suggestions)
                    _localityField(primary),
                    const SizedBox(height: 16),

                    // Zipcode & Location Button
                    _zipcodeRow(primary),

                    const SizedBox(height: 24),

                    // Teaching Details Section
                    _SectionHeader(
                      icon: Icons.school_outlined,
                      title: 'Teaching Details',
                      primary: primary,
                    ),
                    const SizedBox(height: 16),

                    // Boards (multi)
                    _boardsCard(context, primary),
                    const SizedBox(height: 12),
                    // Classes (multi)
                    _classesCard(context, primary),
                    const SizedBox(height: 12),

                    // Subjects (multi)
                    _subjectsCard(context, primary),
                    const SizedBox(height: 24),

                    // Qualification & Experience Section
                    _SectionHeader(
                      icon: Icons.workspace_premium_outlined,
                      title: 'Qualification & Experience',
                      primary: primary,
                    ),
                    const SizedBox(height: 16),
                    _qualificationField(primary),
                    const SizedBox(height: 16),
                    // Experience
                    _experienceField(primary),

                    const SizedBox(height: 16),

                    _teachingModeField(context, primary),

                    const SizedBox(height: 24),

                    // Fee Range Section
                    _SectionHeader(
                      icon: Icons.currency_rupee,
                      title: 'Fee Range',
                      primary: primary,
                    ),
                    const SizedBox(height: 16),

                    // Fee range
                    _feeRangeRow(primary),

                    const SizedBox(height: 24),

                    // ID Verification Section
                    _SectionHeader(
                      icon: Icons.badge_outlined,
                      title: 'ID Verification',
                      primary: primary,
                    ),
                    const SizedBox(height: 16),

                    // ID Type
                    _idTypeField(context, primary),

                    const SizedBox(height: 16),

                    // ID images (Front & Back)
                    Row(
                      children: [
                        Expanded(
                          child: _idUploadBox(
                            "Front ID",
                            _frontIdImage,
                            _frontIdUrl,
                            "front",
                            error: _frontIdError,
                            primary: primary,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _idUploadBox(
                            "Back ID",
                            _backIdImage,
                            _backIdUrl,
                            "back",
                            error: _backIdError,
                            primary: primary,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 32),

                    // Submit Button
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton.icon(
                        onPressed: onSavePressed,
                        icon: const Icon(Icons.check_circle_outline, size: 24),
                        label: const Text(
                          "Save and Proceed",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: Colors.white,
                          elevation: 2,
                          shadowColor: primary.withValues(alpha: 0.4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
          if (_overlayLoading)
            Container(
              color: Colors.black.withValues(alpha: 0.25),
              alignment: Alignment.center,
              child: const CircularProgressIndicator(),
            ),
        ],
      ),
    );
  }
}
