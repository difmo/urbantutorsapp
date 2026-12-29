part of 'student_profile_screen.dart';

abstract class _StudentProfileScreenSections extends _StudentProfileScreenBase {
  InputDecoration _dec(String label,
      {IconData? icon, Widget? suffixIcon, String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon:
          icon != null ? Icon(icon, color: AppColors.primaryColor) : null,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.grey.shade100,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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
        borderSide: BorderSide(color: AppColors.primaryColor),
      ),
    );
  }

  // UI helpers
  Widget _sectionCard({required String title, required List<Widget> children}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }

  Widget _textField(
    String label,
    TextEditingController c, {
    required IconData icon,
    String? hint,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    TextCapitalization? textCapitalization,
    int? maxLength,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: TextFormField(
        controller: c,
        keyboardType: keyboardType,
        maxLength: maxLength,
        buildCounter: maxLength != null
            ? (_,
                    {required int currentLength,
                    required bool isFocused,
                    required int? maxLength}) =>
                null
            : null,
        inputFormatters: inputFormatters,
        textCapitalization: textCapitalization ??
            (keyboardType == TextInputType.phone ||
                    keyboardType == TextInputType.number ||
                    keyboardType == TextInputType.emailAddress
                ? TextCapitalization.none
                : TextCapitalization.words),
        decoration: _dec(label, icon: icon, hint: hint)
            .copyWith(counterText: maxLength != null ? '' : null),
        validator: validator ??
            (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
      ),
    );
  }

  Widget _photoSection(StudentProfileDataNew? prof) {
    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.primaryColor, width: 1),
              shape: BoxShape.circle,
            ),
            child: CircleAvatar(
              radius: 44,
              backgroundImage: _avatarProvider(),
              backgroundColor: Colors.grey.shade300,
              child: _avatarProvider() == null
                  ? Text(
                      _initialFromName(prof?.studentName),
                      style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: Colors.white),
                    )
                  : null,
            ),
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: InkWell(
              onTap: _showPickerOptions,
              child: const CircleAvatar(
                radius: 16,
                child: Icon(Icons.camera_alt, size: 16, color: Colors.white),
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _academicsSection() {
    return _sectionCard(
      title: 'Academics:',
      children: [
        // Board
        Obx(() {
          final boards = _master.masterData.value?.data.boardLead ?? [];
          final hasBoard = boards.any((b) => b.boardId == _boardId);
          return DropdownButtonFormField<int>(
            key: ValueKey('board_$_boardId'),
            initialValue: hasBoard ? _boardId : null,
            isExpanded: true,
            decoration: _dec(selectedBoardName ?? 'Board', icon: Icons.school),
            items: boards
                .map((b) => DropdownMenuItem<int>(
                      value: b.boardId,
                      child: Text(b.boardLabel),
                    ))
                .toList(),
            onChanged: (val) {
              setState(() {
                _boardId = val;
                _classId = null;
                for (final b in boards) {
                  if (b.boardId == val) {
                    selectedBoardName = b.boardLabel;
                    break;
                  }
                }
              });
              if (val != null) _leadMeta.loadClasses(val);
            },
            validator: (v) => v == null ? 'Please select board' : null,
          );
        }),
        const SizedBox(height: 12),

        // Class
        Obx(() {
          final classes = _leadMeta.classes;
          final busy = _leadMeta.isFetchingClasses.value;
          final hasClass = classes.any((c) => c.classId == _classId);
          return DropdownButtonFormField<int>(
            key: ValueKey('class_$_classId'),
            initialValue: hasClass ? _classId : null,
            isExpanded: true,
            decoration: _dec(selectedClassName ?? 'Class',
                icon: Icons.menu_book,
                suffixIcon: busy
                    ? const Padding(
                        padding: EdgeInsets.all(12.0),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : null),
            items: classes
                .map((c) => DropdownMenuItem<int>(
                      value: c.classId,
                      child: Text(c.className),
                    ))
                .toList(),
            onChanged: (_boardId == null)
                ? null
                : (val) {
                    setState(() {
                      _classId = val;
                      for (final c in classes) {
                        if (c.classId == val) {
                          selectedClassName = c.className;
                          break;
                        }
                      }
                    });
                  },
            validator: (v) => v == null ? 'Please select class' : null,
          );
        }),
      ],
    );
  }

  Widget _locationSection() {
    return _sectionCard(
      title: 'Location:',
      children: [
        RawAutocomplete<String>(
          focusNode: _localityFocusNode,
          textEditingController: _localityCtrl,
          optionsBuilder: (TextEditingValue tev) {
            final q = tev.text.trim();
            if (q.isEmpty) {
              return const Iterable<String>.empty();
            }
            return _loc.suggestions;
          },
          onSelected: (val) {
            _localityCtrl.text = val;
            _loc.onQueryChanged('');
          },
          fieldViewBuilder: (context, textCtrl, focusNode, onFieldSubmitted) {
            return TextFormField(
              controller: textCtrl,
              focusNode: focusNode,
              textCapitalization: TextCapitalization.words,
              onChanged: (val) {
                _loc.onQueryChanged(val);
              },
              decoration: _dec(
                'Locality',
                icon: Icons.location_on_outlined,
                suffixIcon: Obx(() => _loc.isSearching.value
                    ? const Padding(
                        padding: EdgeInsets.all(10),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : const SizedBox.shrink()),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Please enter locality'
                  : null,
              onFieldSubmitted: (_) => onFieldSubmitted(),
            );
          },
          optionsViewBuilder: (context, onSelected, options) {
            return Align(
              alignment: Alignment.topLeft,
              child: Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(8),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: 280,
                    maxWidth: MediaQuery.of(context).size.width - 32,
                  ),
                  child: Obx(() {
                    final list = _loc.suggestions.toList();
                    return ListView.separated(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final item = list[i];
                        return ListTile(
                          dense: true,
                          title: Text(item),
                          onTap: () => onSelected(item),
                        );
                      },
                    );
                  }),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _zipcodeRow(Color primary) {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: TextFormField(
            controller: pinCodeController,
            keyboardType: TextInputType.number,
            maxLength: 6,
            buildCounter: (_,
                    {required int currentLength,
                    required bool isFocused,
                    required int? maxLength}) =>
                null,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            decoration: InputDecoration(
              labelText: "Zipcode",
              counterText: '',
              prefixIcon: const Icon(Icons.pin_drop_outlined),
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
                return 'Zipcode is required';
              }
              if (v.trim().length != 6) {
                return 'Invalid Zipcode';
              }
              return null;
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: ElevatedButton.icon(
            onPressed: _getCurrentLocation,
            icon: const Icon(Icons.my_location, size: 18),
            label: const Text('Use GPS'),
            style: ElevatedButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
