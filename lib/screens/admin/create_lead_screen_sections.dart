part of 'create_lead_screen.dart';

abstract class _CreateLeadScreenSections extends _CreateLeadScreenBase {
  InputDecoration _dec(String label, {IconData? icon, Widget? suffix}) =>
      InputDecoration(
        labelText: label,
        prefixIcon:
            icon != null ? Icon(icon, color: Colors.grey.shade600) : null,
        suffixIcon: suffix,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.primaryColor, width: 2),
        ),
        filled: true,
        fillColor: Colors.grey.shade50,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      );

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
      decoration: _dec(label, icon: icon, suffix: suffix),
    );
  }

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryColor,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _localitySection() {
    return LocalityField(
      controller: localityCtrl,
      location: _loc,
      decoration: (suffix) =>
          _dec('Locality', icon: Icons.map_outlined, suffix: suffix),
      validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
    );
  }

  Widget _classDropdown() {
    return Obx(() {
      final classes = _lead.classes;
      final fetching = _lead.isFetchingClasses.value;
      return DropdownButtonFormField<int>(
        isExpanded: true,
        initialValue: classId,
        decoration: _dec('Class',
            icon: Icons.class_outlined,
            suffix: fetching
                ? const Padding(
                    padding: EdgeInsets.all(10),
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
        onChanged: (boardId == null)
            ? null
            : (val) async {
                setState(() {
                  classId = val;
                  subjectId = null;
                });
                if (val != null && boardId != null) {
                  await _lead.loadSubjects(classId: val, boardId: boardId!);
                }
              },
        validator: (v) => v == null ? 'Required' : null,
      );
    });
  }

  Widget _subjectDropdown() {
    return Obx(() {
      final subjects = _lead.subjects;
      final fetching = _lead.isFetchingSubjects.value;
      return DropdownButtonFormField<int>(
        isExpanded: true,
        initialValue: subjectId,
        decoration: _dec('Subject',
            icon: Icons.book_outlined,
            suffix: fetching
                ? const Padding(
                    padding: EdgeInsets.all(10),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : null),
        items: subjects
            .map((s) => DropdownMenuItem<int>(
                  value: s.subjectId,
                  child: Text(s.subjectName),
                ))
            .toList(),
        onChanged: (boardId == null || classId == null)
            ? null
            : (val) => setState(() => subjectId = val),
        validator: (v) => v == null ? 'Required' : null,
      );
    });
  }

  Widget _submitBar() {
    return SafeArea(
      top: false,
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _submitting ? null : _submitForm,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryColor,
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: _submitting
              ? const SizedBox(
                  height: 24,
                  width: 24,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 3,
                  ),
                )
              : Text(
                  _isEditing
                      ? 'Update Lead'
                      : (_isRepost ? 'Post Lead' : 'Submit Lead'),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
        ),
      ),
    );
  }
}
