part of 'admin_profile_screen.dart';

abstract class _AdminProfileScreenSections extends _AdminProfileScreenActions {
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
    String? Function(String?)? validator,
    TextCapitalization? textCapitalization,
    int? maxLength,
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
        inputFormatters: [
          if (inputFormatters != null) ...inputFormatters,
        ],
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

  Widget _photosSection(AdminProfileData? prof) {
    return Center(
      child: SizedBox(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // LEFT: Profile image
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _EditableCircle(
                          size: 120,
                          borderColor: AppColors.primaryColor,
                          image: _profileImageProvider(),
                          fallbackChild: Text(
                            (() {
                              final name = (prof?.fullName ?? 'A').trim();
                              return name.isEmpty
                                  ? 'A'
                                  : name.characters.first.toUpperCase();
                            })(),
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          onEdit: _showProfilePickerOptions,
                          showEditBadge: true,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Profile ',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 24),

                  // RIGHT: Agency logo
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _EditableCircle(
                          size: 120,
                          borderColor: AppColors.primaryColor,
                          image: _agencyLogoProvider(),
                          fallbackChild: const Icon(
                            Icons.apartment_rounded,
                            color: Colors.white,
                            size: 36,
                          ),
                          onEdit: _showAgencyPickerOptions,
                          showEditBadge: true,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Agency logo',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _basicSection() {
    return _sectionCard(
      title: 'Basic:',
      children: [
        _textField('Full Name', _fullNameCtrl,
            icon: Icons.person,
            hint: 'Your name',
            textCapitalization: TextCapitalization.words),
        _textField(
          'Phone Number',
          _phoneCtrl,
          icon: Icons.call,
          hint: 'Phone',
          keyboardType: TextInputType.phone,
          maxLength: 10,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(10),
          ],
          validator: (v) =>
              (v == null || !RegExp(r'^\d{10}$').hasMatch(v.trim()))
                  ? 'Enter 10-digit number'
                  : null,
        ),
        _textField(
          'Email',
          _emailCtrl,
          icon: Icons.email,
          hint: 'Email',
          keyboardType: TextInputType.emailAddress,
          validator: (v) {
            final s = (v ?? '').trim();
            if (s.isEmpty) return 'Required';
            final ok = RegExp(
                    r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$")
                .hasMatch(s);
            return ok ? null : 'Invalid email';
          },
        ),
      ],
    );
  }

  Widget _professionalSection() {
    return _sectionCard(
      title: 'Professional:',
      children: [
        _textField(
          'Agency Name',
          _agencyNameCtrl,
          icon: Icons.apartment_rounded,
          hint: 'Agency / Institute name',
          textCapitalization: TextCapitalization.words,
        ),
        _textField('Years in Bussiness', _bussinessInYearCtrl,
            icon: Icons.work_history_rounded,
            hint: 'e.g., 3',
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly]),
        _textField(
          'Facebook Page Link',
          _fbPageLinkCtrl,
          icon: Icons.facebook,
          hint: 'Facebook Page Link',
        ),
        _textField(
          'Instagram Page Link',
          _instaLinkCtrl,
          icon: Icons.face,
          hint: 'Insta Link',
        ),
        _textField(
          'Whatsapp Community / Group Link',
          _teleLinkCtrl,
          icon: Icons.telegram,
          hint: 'Whatsapp Link',
        ),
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
            if (q.isEmpty) return const Iterable<String>.empty();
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
                borderRadius: BorderRadius.circular(12),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: 280,
                    maxWidth: MediaQuery.of(context).size.width - 40,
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
                          leading: const Icon(Icons.location_on, size: 20),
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
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: _textField(
                'Zipcode',
                _zipcodeCtrl,
                icon: Icons.pin_drop_outlined,
                keyboardType: TextInputType.number,
                maxLength: 6,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                validator: (v) => (v != null && v.isNotEmpty && v.length != 6)
                    ? 'Invalid Zipcode'
                    : null,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: Container(
                margin: const EdgeInsets.only(top: 4, bottom: 6),
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _locLoading ? null : _getCurrentLocation,
                  icon: _locLoading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.my_location, size: 18),
                  label: Text(_locLoading ? '' : 'Use GPS'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _bankSection() {
    return _sectionCard(
      title: 'Bank Account Details: ',
      children: [
        _textField(
          'Account Holder Name',
          _accountHolderNameCtrl,
          icon: Icons.apartment_rounded,
          hint: 'Account Holder Name',
          textCapitalization: TextCapitalization.words,
        ),
        _textField(
          'Bank Name',
          _bankNameCtrl,
          icon: Icons.apartment_rounded,
          hint: 'Bank Name',
          textCapitalization: TextCapitalization.words,
        ),
        _textField('Account Number', _accountNumberCtrl,
            icon: Icons.work_history_rounded,
            hint: 'Account Number',
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly]),
        _textField('IFSC Code', _ifscCodeCtrl,
            icon: Icons.work_history_rounded,
            hint: 'IFSC Code',
            keyboardType: TextInputType.text,
            inputFormatters: [
              UpperCaseTextFormatter(),
            ]),
      ],
    );
  }
}
