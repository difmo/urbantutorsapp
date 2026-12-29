part of 'search_tutor_screen.dart';

abstract class _SearchTutorScreenSections extends _SearchTutorScreenBase {
  InputDecoration _fieldDec(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide:
            const BorderSide(color: _SearchTutorScreenBase.blue, width: 1.2),
      ),
    );
  }

  Widget _dropdownDec(Widget child) {
    final theme = _themeData ?? ThemeData.light();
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
      child: child,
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
        fillColor: Colors.grey.shade50,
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

  Widget _boardDropdown() {
    return Obx(() {
      final boards = _md.masterData.value?.data.boardLead ?? [];
      return _dropdownDec(
        DropdownButtonFormField<int>(
          isExpanded: true,
          initialValue: boardId,
          dropdownColor: Colors.white,
          icon: const Icon(Icons.expand_more_rounded, color: Color(0xFF9CA3AF)),
          decoration: _fieldDec('Select Board'),
          items: boards
              .map((b) => DropdownMenuItem<int>(
                    value: b.boardId,
                    child: Text(b.boardLabel.toString(),
                        overflow: TextOverflow.ellipsis),
                  ))
              .toList(),
          onChanged: (val) {
            AppLog.i('[UI] Board changed → $val');
            setState(() {
              boardId = val;
              classId = null;
              subjectId = null;
            });
            if (val != null) _lead.loadClasses(val);
          },
          validator: (v) => v == null ? 'Required' : null,
        ),
      );
    });
  }

  Widget _classDropdown() {
    return Obx(() {
      final classes = _lead.classes;
      final fetching = _lead.isFetchingClasses.value;
      return _dropdownDec(
        DropdownButtonFormField<int>(
          isExpanded: true,
          initialValue: classId,
          dropdownColor: Colors.white,
          icon: const Icon(Icons.expand_more_rounded, color: Color(0xFF9CA3AF)),
          decoration: _fieldDec('Select Class').copyWith(
            suffixIcon: fetching
                ? const Padding(
                    padding: EdgeInsets.all(10),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : null,
          ),
          items: classes
              .map((c) => DropdownMenuItem<int>(
                    value: c.classId,
                    child: Text(c.className, overflow: TextOverflow.ellipsis),
                  ))
              .toList(),
          onChanged: (boardId == null)
              ? null
              : (val) {
                  AppLog.i('[UI] Class changed → $val');
                  setState(() {
                    classId = val;
                    subjectId = null;
                  });
                  if (val != null && boardId != null) {
                    _lead.loadSubjects(classId: val, boardId: boardId!);
                  }
                },
          validator: (v) => v == null ? 'Required' : null,
        ),
      );
    });
  }

  Widget _subjectDropdown() {
    return Builder(builder: (context) {
      final disabled = classId == null || boardId == null;

      return Autocomplete<SubjectOption>(
        displayStringForOption: (opt) => opt.name,
        optionsBuilder: (TextEditingValue tev) {
          if (disabled) {
            return const Iterable<SubjectOption>.empty();
          }
          final List<SubjectOption> subjectOptions = _lead.subjects
              .map<SubjectOption>((s) => SubjectOption(
                    id: s.subjectId,
                    name: s.subjectName,
                  ))
              .where((o) => o.id != 0 && o.name.isNotEmpty)
              .toList();
          final q = tev.text.trim().toLowerCase();
          if (q.isEmpty) return subjectOptions;
          return subjectOptions.where((o) => o.name.toLowerCase().contains(q));
        },
        onSelected: (opt) {
          setState(() => subjectId = opt.id);
        },
        fieldViewBuilder: (context, textCtrl, focusNode, onFieldSubmitted) {
          return TextFormField(
            controller: textCtrl,
            focusNode: focusNode,
            enabled: !disabled,
            textCapitalization: TextCapitalization.words,
            onChanged: (val) {
              if (val.isEmpty && subjectId != null) {
                setState(() => subjectId = null);
              }
            },
            decoration: _fieldDec('Select Subject').copyWith(
              hintText: 'Search subject',
              suffixIcon: Obx(() => _lead.isFetchingSubjects.value
                  ? const Padding(
                      padding: EdgeInsets.all(10),
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : const Icon(Icons.search, color: Color(0xFF9CA3AF))),
            ),
            validator: (_) => subjectId == null ? 'Required' : null,
            onFieldSubmitted: (_) => onFieldSubmitted(),
          );
        },
        optionsViewBuilder: (context, onSelected, options) {
          return Align(
            alignment: Alignment.topLeft,
            child: Material(
              elevation: 4,
              borderRadius: BorderRadius.circular(12),
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxHeight: 260, minWidth: 280),
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  itemCount: options.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final opt = options.elementAt(index);
                    return ListTile(
                      dense: true,
                      title: Text(opt.name, overflow: TextOverflow.ellipsis),
                      onTap: () => onSelected(opt),
                    );
                  },
                ),
              ),
            ),
          );
        },
      );
    });
  }

  Widget _localityField() {
    return Autocomplete<String>(
      initialValue: TextEditingValue(text: localityCtrl.text),
      optionsBuilder: (TextEditingValue tev) {
        final q = tev.text.trim();
        if (q.isEmpty) {
          return const Iterable<String>.empty();
        }
        return _loc.suggestions;
      },
      onSelected: (val) {
        AppLog.i('[UI] Locality selected → $val');
        localityCtrl.text = val;
        _loc.onQueryChanged('');
      },
      fieldViewBuilder: (context, textCtrl, focusNode, onFieldSubmitted) {
        return TextFormField(
          controller: textCtrl,
          focusNode: focusNode,
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.words,
          onChanged: (val) {
            if (localityCtrl.text != val) {
              localityCtrl.text = val;
            }
            _loc.onQueryChanged(val);
          },
          decoration: _fieldDec('Enter your Locality').copyWith(
            suffixIcon: Obx(() => _loc.isSearching.value
                ? const Padding(
                    padding: EdgeInsets.all(10),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : const Icon(Icons.location_on_outlined,
                    color: Color(0xFF9CA3AF))),
          ),
          validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
          onFieldSubmitted: (_) => onFieldSubmitted(),
        );
      },
      optionsViewBuilder: (context, onSelected, options) {
        final list = options.toList();
        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(10),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxHeight: 280,
                minWidth: 280,
              ),
              child: ListView.separated(
                padding: EdgeInsets.zero,
                itemCount: list.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (_, i) => ListTile(
                  dense: true,
                  title: Text(list[i]),
                  onTap: () => onSelected(list[i]),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _feeSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Choose Per Hour Fees:',
            style: TextStyle(
                fontWeight: FontWeight.w700, color: Color(0xFF4B5563)),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: SliderTheme(
                  data: (_sliderThemeData ?? const SliderThemeData()).copyWith(
                    trackHeight: 3,
                    thumbShape:
                        const RoundSliderThumbShape(enabledThumbRadius: 10),
                  ),
                  child: Slider(
                    value: _fee,
                    min: 200,
                    max: 3000,
                    divisions: 56,
                    activeColor: _SearchTutorScreenBase.blue,
                    onChanged: (v) => setState(() => _fee = v),
                  ),
                ),
              ),
              Text(
                '₹${_fee.round()}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF111827),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
