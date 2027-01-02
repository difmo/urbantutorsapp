// lib/screens/tutor/create_lead_screen.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:urbantutorsapp/widgets/locality_field.dart';
import 'package:urbantutorsapp/utils/geo_helper.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:urbantutorsapp/controllers/coins_controller.dart';

import 'package:urbantutorsapp/controllers/lead_create_controller.dart';
import 'package:urbantutorsapp/controllers/profile_update_controller.dart';
import 'package:urbantutorsapp/models/lead__model.dart';
import 'package:urbantutorsapp/screens/controllers/masterdata_controller.dart';
import 'package:urbantutorsapp/screens/controllers/lead_meta_controller.dart';
import 'package:urbantutorsapp/screens/controllers/location_controller.dart';
import 'package:urbantutorsapp/screens/tutor/tutor_coins_screen.dart';
import 'package:urbantutorsapp/theme/theme_constants.dart';
import 'package:urbantutorsapp/utils/form_check.dart';
import 'package:urbantutorsapp/utils/max_hits_store.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';
import 'package:urbantutorsapp/models/lead_create_model_request.dart';
import 'package:urbantutorsapp/services/api_exception.dart';
import 'package:urbantutorsapp/widgets/admin_drawer.dart';

part 'create_lead_screen_state.dart';
part 'create_lead_screen_sections.dart';
part 'create_lead_screen_widgets.dart';

class CreateLeadScreen extends StatefulWidget {
  final StudentLead? lead;
  final bool? repost; // <-- if not null, we're editing
  final bool? edit;
  const CreateLeadScreen({super.key, this.lead, this.repost, this.edit});

  @override
  State<CreateLeadScreen> createState() => _CreateLeadScreenState();
}

class _CreateLeadScreenState extends _CreateLeadScreenSections {
  @override
  Widget build(BuildContext context) {
    final primary = AppColors.primaryColor;
    final accent = AppColors.accentColor;
    return Scaffold(
      backgroundColor: Colors.white,
      key: _scaffoldKey,
      extendBodyBehindAppBar: true,
      endDrawer: Admindrawer(),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        toolbarHeight: 76,
        titleSpacing: 0,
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
        title: Obx(() {
          final loadingCoins = _c.loadingCoins.value || _c.loadingMyCoins.value;
          final wallet = _c.myCoins.value;
          final balanceNum = _toNum(wallet?.available);
          final balanceText = balanceNum.toStringAsFixed(0);

          final prof = _p.adminProfileData.value;
          final name = (prof?.tutorburoName ?? prof?.fullName)?.trim() ?? '';
          final displayName =
              name.isEmpty ? 'Bureau' : name.split(RegExp(r'\s+')).first;

          if (loadingCoins && wallet == null && prof == null) {
            return const SizedBox(
              height: 24,
              child: Align(
                alignment: Alignment.centerLeft,
                child: CircularProgressIndicator(color: Colors.white),
              ),
            );
          }
          return _Header(
            primary: primary,
            accent: accent,
            title: _isEditing
                ? 'Edit Lead'
                : (_isRepost ? 'Repost Lead' : 'Create New Lead'),
            initial: (displayName.isEmpty ? 'S' : displayName[0].toUpperCase()),
            greeting: "Transactions",
            name: displayName,
            balance: balanceText,
            onCoinTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TutorCoinsScreen()),
              );
            },
          );
        }),
        actions: [
          Builder(
            builder: (ctx) => IconButton(
              icon: const Icon(
                Icons.menu,
                color: Colors.white,
                size: 45,
              ),
              onPressed: () => Scaffold.maybeOf(ctx)?.openEndDrawer(),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            // Red messages clear as soon as the field is corrected.
            autovalidateMode: AutovalidateMode.onUserInteractionIfError,
            child: Column(
              children: [
                _sectionTitle('Student Details: '),

                _buildTextField(
                  label: 'Student/Parent Name',
                  controller: nameCtrl,
                  icon: Icons.person_outline,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 16),

                _buildTextField(
                  label: 'Mobile Number',
                  controller: phoneCtrl,
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [LengthLimitingTextInputFormatter(10)],
                  validator: (v) =>
                      (v == null || !RegExp(r'^\d{10}$').hasMatch(v))
                          ? 'Enter 10-digit number'
                          : null,
                ),
                const SizedBox(height: 16),

                // Locality with server-backed autocomplete
                _localitySection(),
                const SizedBox(height: 24),

                _sectionTitle('Lead Info: '),

                // BOARD
                Obx(() {
                  final boards = _md.masterData.value?.data.boardLead ?? [];
                  return DropdownButtonFormField<int>(
                    isExpanded: true,
                    initialValue: boardId,
                    decoration: _dec('Board', icon: Icons.school_outlined),
                    items: boards
                        .map((b) => DropdownMenuItem<int>(
                              value: b.boardId,
                              child: Text(b.boardLabel.toString()),
                            ))
                        .toList(),
                    onChanged: (val) async {
                      setState(() {
                        boardId = val;
                        classId = null;
                        subjectId = null;
                      });
                      if (val != null) {
                        await _lead.loadClasses(val);
                      }
                    },
                    validator: (v) => v == null ? 'Required' : null,
                  );
                }),
                const SizedBox(height: 16),

                // CLASS
                _classDropdown(),
                const SizedBox(height: 16),

                // SUBJECT
                _subjectDropdown(),

                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: teachingMode,
                  decoration: _dec('Teaching Mode', icon: Icons.wifi),
                  items: _CreateLeadScreenBase._modes
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) => setState(() => teachingMode = v),
                  validator: (v) => v == null ? 'Required' : null,
                ),
                const SizedBox(height: 16),

                _buildTextField(
                  label: 'Zipcode',
                  controller: _zipcodeCtrl,
                  icon: Icons.pin_drop_outlined,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  validator: (v) =>
                      (v?.trim().length ?? 0) != 6 ? 'Invalid' : null,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: maxHits,
                  decoration: _dec('Max Hits', icon: Icons.touch_app_outlined),
                  hint: const Text('Not set'),
                  items: _CreateLeadScreenBase._maxHitsList
                      .map((max) => DropdownMenuItem(
                          value: max,
                          child: Row(
                            children: [
                              Text(
                                max,
                                textAlign: TextAlign.end,
                                style: TextStyle(color: AppColors.primaryColor),
                              ),
                            ],
                          )))
                      .toList(),
                  onChanged: (v) => setState(() => maxHits = v),
                  validator: (v) => v == null ? 'Choose Max Hits' : null,
                ),
                const SizedBox(height: 16),
                _sectionTitle('Session Info: '),

                const SizedBox(height: 16),

                _buildTextField(
                  label: 'Fee (₹300 to ₹3000 per hour)',
                  controller: feeCtrl,
                  icon: Icons.currency_rupee,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(4),
                  ],
                  validator: (v) {
                    final n = int.tryParse((v ?? '').trim());
                    return n == null || n < 300 || n > 3000
                        ? 'Enter a fee from ₹300 to ₹3000'
                        : null;
                  },
                ),

                const SizedBox(height: 16),

                _buildTextField(
                  label: 'Required Coins (100 to 300)',
                  controller: coinsCtrl,
                  icon: Icons.monetization_on_outlined,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly, // only 0-9
                    LengthLimitingTextInputFormatter(3), // up to 3 digits
                    RangeIntFormatter(
                        min: 1, max: 300), // clamp to 1–300 while typing
                  ],
                  validator: (v) {
                    final n = int.tryParse((v ?? '').trim());
                    if (n == null || n < 100 || n > 300) {
                      return 'Enter a value from 100 to 300';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),
                TextFormField(
                  controller: remarksCtrl,
                  textCapitalization: TextCapitalization.sentences,
                  textAlign: TextAlign.start, // left-align text
                  textAlignVertical:
                      TextAlignVertical.top, // <-- top align vertically
                  minLines: 3,
                  maxLines: 4, // or null to grow freely
                  scrollPadding: EdgeInsets.zero,
                  decoration: _dec(
                    'Any Remark',
                    icon: Icons.note_alt_outlined,
                  ).copyWith(
                    alignLabelWithHint: true, // label sits at the top
                  ),
                ),

                const SizedBox(height: 24),
                _submitBar(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
