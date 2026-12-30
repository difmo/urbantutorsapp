part of 'tutor_profile_form.dart';

abstract class _TutorProfileFormScreenTeachingSections
    extends _TutorProfileFormScreenPersonalSections {
  List<String> _labelsFor(List<int> selectedIds, List<OptionInt> all,
      {Map<int, String>? fallbackNames}) {
    final map = {for (final o in all) o.id: o.label};
    return selectedIds
        .map((id) => map[id] ?? fallbackNames?[id] ?? '')
        .where((s) => s.isNotEmpty)
        .toList();
  }

  Widget _boardsCard(BuildContext context, Color primary) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _MultiSelectTile(
            label: 'Boards you Teach',
            icon: Icons.dashboard_outlined,
            selectedNames: _labelsFor(
              _selBoardIds,
              (_master.masterData.value?.data.boardLead ?? [])
                  .map((b) => OptionInt(b.boardId, b.boardLabel))
                  .toList(),
              fallbackNames: _knownBoardNames,
            ),
            primary: primary,
            onTap: () async {
              final options = (_master.masterData.value?.data.boardLead ?? [])
                  .map((b) => OptionInt(b.boardId, b.boardLabel))
                  .toList();

              if (!context.mounted) return;

              final picked = await _showMultiSelect(
                context,
                title: 'Select Boards',
                options: options,
                initial: _selBoardIds,
              );
              if (picked != null) {
                setState(() {
                  _selBoardIds
                    ..clear()
                    ..addAll(picked);
                  for (final id in picked) {
                    final found = options.firstWhereOrNull((b) => b.id == id);
                    if (found != null && found.label.isNotEmpty) {
                      _knownBoardNames[id] = found.label;
                    }
                  }
                  _boardError = false;
                });

                if (_selBoardIds.isEmpty) {
                  setState(() {
                    _selClassIds.clear();
                    _selSubjectIds.clear();
                  });
                } else {
                  await _syncTeaching();
                }
              }
            },
          ),
          if (_boardError)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Text(
                'Select at least one board',
                style: TextStyle(
                  color: Colors.red.shade700,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _classesCard(BuildContext context, Color primary) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _MultiSelectTile(
            label: 'Classes you Teach',
            icon: Icons.class_outlined,
            selectedNames: _labelsFor(
              _selClassIds,
              _classOptions(),
              fallbackNames: _knownClassNames,
            ),
            primary: primary,
            onTap: () async {
              if (_selBoardIds.isEmpty) {
                Get.snackbar(
                  'Select Board',
                  'Please select at least one Board first',
                  snackPosition: SnackPosition.BOTTOM,
                );
                return;
              }
              if (await _syncTeaching() == null) return;
              final options = _classOptions();

              if (!context.mounted) return;

              final picked = await _showMultiSelect(
                context,
                title: 'Select Classes',
                options: options,
                initial: _selClassIds,
              );
              if (picked != null) {
                setState(() {
                  _selClassIds
                    ..clear()
                    ..addAll(picked);
                  _classError = false;
                });

                await _syncTeaching();
              }
            },
          ),
          if (_classError)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Text('Select at least one class',
                  style: TextStyle(color: Colors.red.shade700, fontSize: 12)),
            ),
        ],
      ),
    );
  }

  Widget _subjectsCard(BuildContext context, Color primary) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _MultiSelectTile(
            label: 'Subjects you Teach',
            icon: Icons.menu_book_outlined,
            selectedNames: _labelsFor(
              _selSubjectIds,
              _subjectOptions(),
              fallbackNames: _knownSubjectNames,
            ),
            primary: primary,
            onTap: () async {
              if (_selBoardIds.isEmpty || _selClassIds.isEmpty) {
                Get.snackbar(
                  'Select Class',
                  'Please select Boards and Classes first',
                  snackPosition: SnackPosition.BOTTOM,
                );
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
              final TeachingCatalog? catalog;
              try {
                catalog = await _syncTeaching(silent: true);
              } finally {
                if (Get.isDialogOpen == true) {
                  // Not Get.back(): it closes an open snackbar instead.
                  Get.key.currentState?.pop();
                }
              }

              if (catalog == null) {
                _teachingLoadFailed();
                return;
              }
              final options = _subjectOptions();

              if (!context.mounted) return;

              final picked = await _showMultiSelect(
                context,
                title: 'Select Subjects',
                options: options,
                initial: _selSubjectIds,
              );
              if (picked != null) {
                setState(() {
                  _selSubjectIds
                    ..clear()
                    ..addAll(picked);
                  _subjectError = false;
                });
              }
            },
          ),
          if (_subjectError)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Text('Select at least one subject',
                  style: TextStyle(color: Colors.red.shade700, fontSize: 12)),
            ),
        ],
      ),
    );
  }

  Widget _qualificationField(Color primary) {
    return TextFormField(
      controller: _qualificationCtrl,
      keyboardType: TextInputType.text,
      textCapitalization: TextCapitalization.words,
      decoration: InputDecoration(
        labelText: "Qualification",
        hintText: "e.g., B.Ed, M.Sc, PhD",
        prefixIcon: const Icon(Icons.school),
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primary, width: 2),
        ),
      ),
      validator: (v) {
        if (v == null || v.trim().isEmpty) {
          return 'Qualification is required';
        }
        return null;
      },
    );
  }

  Widget _experienceField(Color primary) {
    return DropdownButtonFormField<String>(
      isExpanded: true,
      decoration: InputDecoration(
        labelText: "Experience in Years",
        prefixIcon: const Icon(Icons.work_outline),
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primary, width: 2),
        ),
      ),
      initialValue: selectedIdExperienceInYears,
      items: const [
        "Fresher",
        "1",
        "2",
        "3",
        "4",
        "5",
        "6",
        "7",
        "8",
        "9",
        "10",
        "10+"
      ].map((id) => DropdownMenuItem(value: id, child: Text(id))).toList(),
      onChanged: (val) => setState(() => selectedIdExperienceInYears = val),
      validator: (v) {
        if (v == null || v.trim().isEmpty) {
          return 'Experience is required';
        }
        return null;
      },
    );
  }

  Widget _teachingModeField(BuildContext context, Color primary) {
    return Theme(
      data: Theme.of(context).copyWith(
        canvasColor: Colors.white,
        focusColor: Colors.transparent,
        hoverColor: Colors.transparent,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        colorScheme: Theme.of(context).colorScheme.copyWith(
              surface: Colors.white,
              surfaceContainer: Colors.white,
              surfaceContainerHighest: Colors.white,
              surfaceContainerLow: Colors.white,
              surfaceContainerLowest: Colors.white,
            ),
      ),
      child: DropdownButtonFormField<String>(
        isExpanded: true,
        dropdownColor: Colors.white,
        decoration: InputDecoration(
          labelText: "Teaching Mode",
          prefixIcon: const Icon(Icons.computer_outlined),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: primary, width: 2),
          ),
        ),
        key: ValueKey('mode_$selectedIdMode'),
        initialValue:
            _TutorProfileFormScreenBase._modes.contains(selectedIdMode)
                ? selectedIdMode
                : null,
        items: _TutorProfileFormScreenBase._modes
            .map((id) => DropdownMenuItem(
                value: id,
                child: Text(id == 'Both' ? 'Both (Online & Offline)' : id)))
            .toList(),
        onChanged: (val) => setState(() => selectedIdMode = val),
        validator: (v) {
          if (v == null || v.trim().isEmpty) {
            return 'Mode is required';
          }
          return null;
        },
      ),
    );
  }

  Widget _feeRangeRow(Color primary) {
    return Row(
      children: [
        // MIN
        Expanded(
          child: DropdownButtonFormField<int>(
            decoration: InputDecoration(
              labelText: "Minimum Fee",
              prefixIcon: const Icon(Icons.currency_rupee),
              filled: true,
              fillColor: Colors.grey.shade50,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade200),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: primary, width: 2),
              ),
            ),
            initialValue: selectedFeeMin,
            isExpanded: true,
            items: minOptions
                .map((v) => DropdownMenuItem(value: v, child: Text('₹$v/Hr')))
                .toList(),
            onChanged: (val) {
              setState(() {
                selectedFeeMin = val;
                // clamp max >= min & >= 300
                final clampMinForMax =
                    (val == null) ? 300 : (val < 300 ? 300 : val);
                if (selectedFeeMax != null &&
                    selectedFeeMax! < clampMinForMax) {
                  selectedFeeMax = clampMinForMax;
                }
              });
            },
            validator: (v) => v == null ? 'Required' : null,
          ),
        ),
        const SizedBox(width: 16),
        // MAX
        Expanded(
          child: DropdownButtonFormField<int>(
            decoration: InputDecoration(
              labelText: "Maximum Fee",
              prefixIcon: const Icon(Icons.currency_rupee),
              filled: true,
              fillColor: Colors.grey.shade50,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade200),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: primary, width: 2),
              ),
            ),
            initialValue: selectedFeeMax,
            isExpanded: true,
            items: maxOptionsBase
                .where((v) =>
                    v >=
                    ((selectedFeeMin == null)
                        ? 300
                        : (selectedFeeMin! < 300 ? 300 : selectedFeeMin!)))
                .map((v) => DropdownMenuItem(value: v, child: Text('₹$v/Hr')))
                .toList(),
            onChanged: (val) => setState(() => selectedFeeMax = val),
            validator: (v) {
              if (v == null) return 'Required';
              final minAllowed = (selectedFeeMin == null)
                  ? 300
                  : (selectedFeeMin! < 300 ? 300 : selectedFeeMin!);
              if (v < minAllowed) {
                return 'Must be ≥ ₹$minAllowed';
              }
              return null;
            },
          ),
        ),
      ],
    );
  }
}
