part of 'tutor_profile.dart';

abstract class _TutorProfileSections extends _TutorProfileActions {
  Widget _buildSliverAppBar(Color primary, Color accent) {
    return SliverAppBar(
      expandedHeight: 60.0,
      floating: false,
      pinned: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      flexibleSpace: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [primary, accent],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: FlexibleSpaceBar(
          titlePadding: const EdgeInsets.only(left: 16, bottom: 16),
          title: Obx(() {
            final wallet = _c.myCoins.value;
            final balanceNum = _toNum(wallet?.available);
            final balanceText = balanceNum.toStringAsFixed(0);

            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(width: 32),
                const Flexible(
                  child: Text(
                    "Edit Profile",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                InkWell(
                  onTap: () {
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const CoinsStudentScreen()));
                  },
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.5)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.monetization_on,
                            color: Colors.amber, size: 14),
                        const SizedBox(width: 4),
                        Text(
                          "$balanceText Coins",
                          style: const TextStyle(
                              color: Colors.white, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                )
              ],
            );
          }),
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.menu, color: Colors.white),
          onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
        ),
      ],
    );
  }

  Widget _buildProfileImage() {
    final prof = _p.tutorprofileData.value;
    final imgProvider = _avatarProvider();
    return Center(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          GestureDetector(
            onTap: () {
              if (imgProvider != null) {
                _showImagePreview(context,
                    title: 'Profile Photo', imageProvider: imgProvider);
              } else {
                _showPickerOptions(type: 'profile');
              }
            },
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primaryColor, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: CircleAvatar(
                radius: 50,
                backgroundImage: imgProvider,
                backgroundColor: Colors.grey.shade200,
                child: imgProvider == null
                    ? Text(
                        (prof?.teacherName ?? '').trim().isEmpty
                            ? 'T'
                            : (prof?.teacherName ?? 'T')
                                .trim()
                                .characters
                                .first
                                .toUpperCase(),
                        style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryColor),
                      )
                    : null,
              ),
            ),
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: InkWell(
              onTap: () => _showPickerOptions(type: 'profile'),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child:
                    const Icon(Icons.camera_alt, size: 18, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard(
      {required String title, required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildBasicInfoSection() {
    return _buildSectionCard(
      title: 'Basic Information',
      children: [
        _buildTextField(
          label: 'Full Name',
          controller: _nameCtrl,
          icon: Icons.person_outline,
          validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
        ),
        const SizedBox(height: 12),
        _buildTextField(
          label: 'Email',
          controller: _emailCtrl,
          icon: Icons.email_outlined,
          keyboardType: TextInputType.emailAddress,
        ),
      ],
    );
  }

  Widget _buildProfessionalInfoSection() {
    return _buildSectionCard(
      title: 'Professional Details',
      children: [
        _buildMultiSelectTile(
          label: 'Boards',
          selectedIds: _selBoardIds,
          options: _boardOptions(),
          fallbackNames: _knownBoardNames,
          onTap: () async {
            final picked = await _showMultiSelect(
              context,
              title: 'Select Boards',
              options: _boardOptions(),
              initial: _selBoardIds,
            );
            if (picked != null) {
              setState(() {
                _selBoardIds
                  ..clear()
                  ..addAll(picked);
                final opts = _boardOptions();
                for (final id in picked) {
                  final found = opts.firstWhereOrNull((b) => b.id == id);
                  if (found != null && found.label.isNotEmpty) {
                    _knownBoardNames[id] = found.label;
                  }
                }
              });
              if (_selBoardIds.isNotEmpty) {
                await _leadMeta.loadClassesForBoards(_selBoardIds);
                for (final c in _leadMeta.classes) {
                  if (c.className.isNotEmpty) {
                    _knownClassNames[c.classId] = c.className;
                  }
                }
                final validClassIds =
                    _leadMeta.classes.map((c) => c.classId).toSet();
                _selClassIds.removeWhere((id) => !validClassIds.contains(id));

                if (_selClassIds.isNotEmpty) {
                  await _leadMeta.loadSubjects1(
                      selClassIds: _selClassIds, selBoardIds: _selBoardIds);
                  final validSubjectIds =
                      _leadMeta.subjects.map((s) => s.subjectId).toSet();
                  if (validSubjectIds.isNotEmpty) {
                    _selSubjectIds.removeWhere((id) =>
                        !validSubjectIds.contains(id) &&
                        !_knownSubjectNames.containsKey(id));
                  }
                } else {
                  _selSubjectIds.clear();
                  _leadMeta.subjects.clear();
                }
                if (mounted) setState(() {});
              } else {
                _selClassIds.clear();
                _selSubjectIds.clear();
                _leadMeta.classes.clear();
                _leadMeta.subjects.clear();
                if (mounted) setState(() {});
              }
            }
          },
        ),
        const SizedBox(height: 12),
        _buildMultiSelectTile(
          label: 'Classes',
          selectedIds: _selClassIds,
          options: _classOptions(),
          fallbackNames: _knownClassNames,
          onTap: () async {
            if (_selBoardIds.isEmpty) {
              Get.snackbar('Notice', 'Please select a Board first');
              return;
            }
            if (_leadMeta.classes.isEmpty) {
              await _leadMeta.loadClassesForBoards(_selBoardIds);
            }
            if (!mounted) return;
            final picked = await _showMultiSelect(
              context,
              title: 'Select Classes',
              options: _classOptions(),
              initial: _selClassIds,
            );
            if (picked != null) {
              setState(() {
                _selClassIds
                  ..clear()
                  ..addAll(picked);
                final opts = _classOptions();
                for (final id in picked) {
                  final found = opts.firstWhereOrNull((c) => c.id == id);
                  if (found != null && found.label.isNotEmpty) {
                    _knownClassNames[id] = found.label;
                  } else {
                    final metaFound = _leadMeta.classes
                        .firstWhereOrNull((c) => c.classId == id);
                    if (metaFound != null && metaFound.className.isNotEmpty) {
                      _knownClassNames[id] = metaFound.className;
                    }
                  }
                }
              });
              if (_selBoardIds.isNotEmpty && _selClassIds.isNotEmpty) {
                await _leadMeta.loadSubjects1(
                    selClassIds: _selClassIds, selBoardIds: _selBoardIds);
                for (final s in _leadMeta.subjects) {
                  if (s.subjectName.isNotEmpty) {
                    _knownSubjectNames[s.subjectId] = s.subjectName;
                  }
                }
                final validSubjectIds =
                    _leadMeta.subjects.map((s) => s.subjectId).toSet();
                if (validSubjectIds.isNotEmpty) {
                  _selSubjectIds.removeWhere((id) =>
                      !validSubjectIds.contains(id) &&
                      !_knownSubjectNames.containsKey(id));
                }
                if (mounted) setState(() {});
              } else {
                _selSubjectIds.clear();
                _leadMeta.subjects.clear();
                if (mounted) setState(() {});
              }
            }
          },
        ),
        const SizedBox(height: 12),
        _buildMultiSelectTile(
          label: 'Subjects',
          selectedIds: _selSubjectIds,
          options: _subjectOptions(),
          fallbackNames: _knownSubjectNames,
          onTap: () async {
            if (_selClassIds.isEmpty) {
              Get.snackbar('Notice', 'Please select Classes first');
              return;
            }
            Get.dialog(
              const Center(
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.all(20.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('Loading subjects...',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              ),
              barrierDismissible: false,
            );
            try {
              if (_selBoardIds.isNotEmpty && _selClassIds.isNotEmpty) {
                await _leadMeta.loadSubjects1(
                    selClassIds: _selClassIds, selBoardIds: _selBoardIds);
                for (final s in _leadMeta.subjects) {
                  if (s.subjectName.isNotEmpty) {
                    _knownSubjectNames[s.subjectId] = s.subjectName;
                  }
                }
              }
            } finally {
              if (Get.isDialogOpen == true) {
                Get.back();
              }
            }
            if (!mounted) return;
            final picked = await _showMultiSelect(
              context,
              title: 'Select Subjects',
              options: _subjectOptions(),
              initial: _selSubjectIds,
            );
            if (picked != null) {
              setState(() {
                _selSubjectIds
                  ..clear()
                  ..addAll(picked);
                final opts = _subjectOptions();
                for (final id in picked) {
                  final found = opts.firstWhereOrNull((s) => s.id == id);
                  if (found != null && found.label.isNotEmpty) {
                    _knownSubjectNames[id] = found.label;
                  } else {
                    final foundMeta = _leadMeta.subjects
                        .firstWhereOrNull((s) => s.subjectId == id);
                    if (foundMeta != null && foundMeta.subjectName.isNotEmpty) {
                      _knownSubjectNames[id] = foundMeta.subjectName;
                    }
                  }
                }
              });
            }
          },
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildDropdown<int>(
                label: 'Min Fee',
                value: selectedFeeMin,
                items: minOptions
                    .map((v) =>
                        DropdownMenuItem(value: v, child: Text('₹$v/Hr')))
                    .toList(),
                onChanged: (val) {
                  setState(() {
                    selectedFeeMin = val;
                    final clampMinForMax =
                        (val == null) ? 300 : (val < 300 ? 300 : val);
                    if (selectedFeeMax != null &&
                        selectedFeeMax! < clampMinForMax) {
                      selectedFeeMax = clampMinForMax;
                    }
                  });
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildDropdown<int>(
                label: 'Max Fee',
                value: selectedFeeMax,
                items: maxOptionsBase
                    .where((v) =>
                        v >=
                        ((selectedFeeMin == null)
                            ? 300
                            : (selectedFeeMin! < 300 ? 300 : selectedFeeMin!)))
                    .map((v) =>
                        DropdownMenuItem(value: v, child: Text('₹$v/Hr')))
                    .toList(),
                onChanged: (val) => setState(() => selectedFeeMax = val),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildTextField(
          label: 'Qualification',
          controller: _qualificationCtrl,
          icon: Icons.school_outlined,
        ),
        const SizedBox(height: 12),
        _buildTextField(
          label: 'Experience (Years)',
          controller: _expCtrl,
          icon: Icons.work_history_outlined,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
        const SizedBox(height: 12),
        _buildDropdown<String>(
          label: 'Teaching Mode',
          value: modeVal,
          items: _TutorProfileBase._modes
              .map((m) => DropdownMenuItem(
                    value: m,
                    child: Text(m == 'Both' ? 'Both (Online & Offline)' : m),
                  ))
              .toList(),
          onChanged: (v) => setState(() => modeVal = v),
        ),
      ],
    );
  }

  Widget _buildLocationSection() {
    return _buildSectionCard(
      title: 'Location Details',
      children: [
        Row(
          children: [
            Expanded(
              child: _buildTextField(
                label: 'Zipcode',
                controller: _zipcodeCtrl,
                icon: Icons.pin_drop_outlined,
                keyboardType: TextInputType.number,
                validator: (v) => (v?.length ?? 0) < 6 ? 'Invalid' : null,
              ),
            ),
            const SizedBox(width: 12),
            Container(
              height: 56,
              width: 56,
              decoration: BoxDecoration(
                color: AppColors.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: _locLoading
                  ? const Center(
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : IconButton(
                      onPressed: _getCurrentLocation,
                      icon: Icon(Icons.my_location,
                          color: AppColors.primaryColor),
                    ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Obx(() {
          final searching = _loc.isSearching.value;
          final opts = _loc.suggestions;
          return Autocomplete<String>(
            optionsBuilder: (TextEditingValue tev) {
              final q = tev.text.trim();
              if (q.isEmpty) return const Iterable<String>.empty();
              return opts;
            },
            onSelected: (val) {
              _localityCtrl.text = val;
              _loc.onQueryChanged('');
            },
            fieldViewBuilder: (context, textCtrl, focusNode, onFieldSubmitted) {
              if (textCtrl.text != _localityCtrl.text) {
                textCtrl.text = _localityCtrl.text;
                textCtrl.selection = TextSelection.fromPosition(
                    TextPosition(offset: textCtrl.text.length));
              }
              textCtrl.addListener(() {
                final q = textCtrl.text;
                if (_localityCtrl.text != q) {
                  _localityCtrl.text = q;
                  _loc.onQueryChanged(q);
                }
              });
              return _buildTextField(
                label: 'Locality',
                controller: textCtrl,
                focusNode: focusNode,
                icon: Icons.location_on_outlined,
                suffix: searching
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : null,
                onSubmitted: (_) => onFieldSubmitted(),
              );
            },
          );
        }),
      ],
    );
  }

  Widget _buildSocialLinksSection() {
    return _buildSectionCard(
      title: 'Social Links',
      children: [
        _buildTextField(
          label: 'Facebook',
          controller: _fbPageLinkCtrl,
          icon: Icons.facebook,
        ),
        const SizedBox(height: 12),
        _buildTextField(
          label: 'Instagram',
          controller: _instaLinkCtrl,
          icon: Icons.camera_alt_outlined,
        ),
        const SizedBox(height: 12),
        _buildTextField(
          label: 'WhatsApp/Telegram',
          controller: _teleLinkCtrl,
          icon: Icons.message_outlined,
        ),
      ],
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: FilledButton(
        onPressed: _saving ? null : _save,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primaryColor,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: _saving
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2))
            : const Text(
                'Save Changes',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
      ),
    );
  }

  Widget _buildShareButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton.icon(
        onPressed: _shareProfile,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryColor,
          side: BorderSide(color: AppColors.primaryColor),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        icon: const Icon(Icons.share),
        label: const Text('Share Profile'),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    IconData? icon,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
    FocusNode? focusNode,
    Widget? suffix,
    Function(String)? onSubmitted,
    TextCapitalization? textCapitalization,
  }) {
    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      validator: validator,
      onFieldSubmitted: onSubmitted,
      textCapitalization: textCapitalization ??
          (keyboardType == TextInputType.phone ||
                  keyboardType == TextInputType.number ||
                  keyboardType == TextInputType.emailAddress
              ? TextCapitalization.none
              : TextCapitalization.words),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon:
            icon != null ? Icon(icon, color: Colors.grey.shade600) : null,
        suffixIcon: suffix != null
            ? Padding(padding: const EdgeInsets.all(12), child: suffix)
            : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.primaryColor, width: 2),
        ),
      ),
    );
  }

  Widget _buildDropdown<T>({
    required String label,
    required T? value,
    required List<DropdownMenuItem<T>> items,
    required Function(T?) onChanged,
  }) {
    final hasValue = value != null && items.any((it) => it.value == value);
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        canvasColor: Colors.white,
        focusColor: Colors.transparent,
        hoverColor: Colors.transparent,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        colorScheme: theme.colorScheme.copyWith(
          surface: Colors.white,
          surfaceContainer: Colors.white,
          surfaceContainerHighest: Colors.white,
          surfaceContainerLow: Colors.white,
          surfaceContainerLowest: Colors.white,
        ),
      ),
      child: DropdownButtonFormField<T>(
        key: ValueKey('${label}_$value'),
        initialValue: hasValue ? value : null,
        items: items,
        onChanged: onChanged,
        dropdownColor: Colors.white,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: AppColors.primaryColor, width: 2),
          ),
        ),
      ),
    );
  }

  Widget _buildMultiSelectTile({
    required String label,
    required List<int> selectedIds,
    required List<OptionInt> options,
    required VoidCallback onTap,
    Map<int, String>? fallbackNames,
  }) {
    final selectedNames =
        _labelsFor(selectedIds, options, fallbackNames: fallbackNames);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(color: Colors.grey.shade700, fontSize: 12)),
            const SizedBox(height: 8),
            if (selectedNames.isEmpty)
              Text('Tap to select',
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 16))
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: selectedNames
                    .map((n) => Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color:
                                AppColors.primaryColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: AppColors.primaryColor
                                    .withValues(alpha: 0.3)),
                          ),
                          child: Text(
                            n,
                            style: TextStyle(
                              color: AppColors.primaryColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ))
                    .toList(),
              ),
          ],
        ),
      ),
    );
  }
}
