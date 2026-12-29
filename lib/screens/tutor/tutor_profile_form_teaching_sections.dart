part of 'tutor_profile_form.dart';

/// Choosing boards, classes, subjects and fees.
abstract class _TutorProfileFormScreenTeachingSections
    extends _TutorProfileFormScreenActions {
  List<String> _labelsFor(List<int> selectedIds, List<OptionInt> all,
      {Map<int, String>? fallbackNames}) {
    final map = {for (final o in all) o.id: o.label};
    return selectedIds
        .map((id) => map[id] ?? fallbackNames?[id] ?? '')
        .where((s) => s.isNotEmpty)
        .toList();
  }

  bool _loadingSubjects = false;

  Future<void> _pickBoards() async {
    final options = _boardOptions;
    final picked = await showMultiSelect(context,
        title: 'Boards', options: options, initial: _selBoardIds);
    if (picked == null || !mounted) return;
    setState(() {
      _selBoardIds
        ..clear()
        ..addAll(picked);
      for (final o in options) {
        if (picked.contains(o.id) && o.label.isNotEmpty) {
          _knownBoardNames[o.id] = o.label;
        }
      }
      if (picked.isEmpty) {
        _selClassIds.clear();
        _selSubjectIds.clear();
      }
      _boardError = false;
    });
    if (picked.isNotEmpty) await _syncTeaching();
  }

  Future<void> _pickClasses() async {
    if (_selBoardIds.isEmpty) {
      return notify('Notice', 'Choose a board first');
    }
    if (await _syncTeaching() == null || !mounted) return;
    final picked = await showMultiSelect(context,
        title: 'Classes', options: _classOptions(), initial: _selClassIds);
    if (picked == null || !mounted) return;
    setState(() {
      _selClassIds
        ..clear()
        ..addAll(picked);
      _classError = false;
    });
    await _syncTeaching();
  }

  Future<void> _pickSubjects() async {
    if (_selBoardIds.isEmpty || _selClassIds.isEmpty) {
      return notify('Notice', 'Choose your classes first');
    }
    setState(() => _loadingSubjects = true);
    final TeachingCatalog? catalog;
    try {
      catalog = await _syncTeaching(silent: true);
    } finally {
      if (mounted) setState(() => _loadingSubjects = false);
    }
    if (!mounted) return;
    if (catalog == null) return _teachingLoadFailed();
    final picked = await showMultiSelect(context,
        title: 'Subjects', options: _subjectOptions(), initial: _selSubjectIds);
    if (picked == null || !mounted) return;
    setState(() {
      _selSubjectIds
        ..clear()
        ..addAll(picked);
      _subjectError = false;
    });
  }

  void _setMinFee(int? v) => setState(() {
        selectedFeeMin = v;
        if (selectedFeeMax != null && selectedFeeMax! < _lowestMax) {
          selectedFeeMax = _lowestMax;
        }
      });

  /// The highest fee can't be under ₹300 or under the lowest fee.
  int get _lowestMax => (selectedFeeMin ?? 0) < 300 ? 300 : selectedFeeMin!;

  Widget _feeRow() => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: AppSelect<int>('Lowest fee',
                value: selectedFeeMin,
                options: {for (final v in minOptions) v: '₹$v / hr'},
                onChanged: _setMinFee),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: AppSelect<int>('Highest fee',
                value: selectedFeeMax,
                options: {
                  for (final v in maxOptionsBase)
                    if (v >= _lowestMax) v: '₹$v / hr'
                },
                onChanged: (v) => setState(() => selectedFeeMax = v)),
          ),
        ],
      );

  List<OptionInt> get _boardOptions => [
        for (final b in _master.masterData.value?.data.boardLead ?? [])
          OptionInt(b.boardId, b.boardLabel)
      ];
}
