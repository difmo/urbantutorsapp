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
                      selBoardIds: _selBoardIds,
                      selClassIds: _selClassIds,
                    );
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
              _leadMeta.classes
                  .map((c) => OptionInt(c.classId, c.className))
                  .toList(),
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
              if (_leadMeta.classes.isEmpty) {
                await _leadMeta.loadClassesForBoards(_selBoardIds);
              }

              final optionsMap = <int, OptionInt>{};
              for (final c in _leadMeta.classes) {
                optionsMap[c.classId] = OptionInt(c.classId, c.className);
              }
              for (final entry in _knownClassNames.entries) {
                optionsMap.putIfAbsent(
                    entry.key, () => OptionInt(entry.key, entry.value));
              }
              final options = optionsMap.values.toList();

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
                  for (final id in picked) {
                    final found = options.firstWhereOrNull((c) => c.id == id);
                    if (found != null && found.label.isNotEmpty) {
                      _knownClassNames[id] = found.label;
                    }
                  }
                  _classError = false;
                });

                if (_selBoardIds.isNotEmpty && _selClassIds.isNotEmpty) {
                  await _leadMeta.loadSubjects1(
                    selBoardIds: _selBoardIds,
                    selClassIds: _selClassIds,
                  );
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
              _leadMeta.subjects
                  .map((s) => OptionInt(
                        s.subjectId,
                        s.subjectName,
                      ))
                  .toList(),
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
              try {
                await _leadMeta.loadSubjects1(
                  selBoardIds: _selBoardIds,
                  selClassIds: _selClassIds,
                );
                for (final s in _leadMeta.subjects) {
                  if (s.subjectName.isNotEmpty) {
                    _knownSubjectNames[s.subjectId] = s.subjectName;
                  }
                }
              } finally {
                if (Get.isDialogOpen == true) {
                  Get.back();
                }
              }

              final optionsMap = <int, OptionInt>{};
              for (final s in _leadMeta.subjects) {
                if (s.subjectName.trim().isEmpty) continue;
                String label = s.subjectName;
                if (s.classId != null &&
                    s.classId! > 0 &&
                    _selClassIds.length > 1) {
                  final cName = _knownClassNames[s.classId!] ??
                      _leadMeta.classes
                          .firstWhereOrNull((c) => c.classId == s.classId!)
                          ?.className;
                  if (cName != null && cName.isNotEmpty) {
                    label = '${s.subjectName} ($cName)';
                  }
                }
                optionsMap[s.subjectId] = OptionInt(s.subjectId, label);
              }
              for (final entry in _knownSubjectNames.entries) {
                if (entry.value.trim().isNotEmpty) {
                  optionsMap.putIfAbsent(entry.key,
                      () => OptionInt(entry.key, entry.value.trim()));
                }
              }
              final options = optionsMap.values.toList();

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
                  for (final id in picked) {
                    final found = options.firstWhereOrNull((s) => s.id == id);
                    if (found != null && found.label.isNotEmpty) {
                      _knownSubjectNames[id] = found.label;
                    } else {
                      final metaFound = _leadMeta.subjects
                          .firstWhereOrNull((s) => s.subjectId == id);
                      if (metaFound != null &&
                          metaFound.subjectName.isNotEmpty) {
                        _knownSubjectNames[id] = metaFound.subjectName;
                      }
                    }
                  }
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
