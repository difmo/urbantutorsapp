part of 'tutor_profile_form.dart';

abstract class _TutorProfileFormScreenPersonalSections
    extends _TutorProfileFormScreenActions {
  Widget _idUploadBox(
    String label,
    XFile? file,
    String? url,
    String type, {
    bool error = false,
    required Color primary,
  }) {
    final bool hasImage = file != null || (url != null && url.isNotEmpty);
    final ImageProvider? imageProvider = file != null
        ? FileImage(File(file.path))
        : (url != null && url.isNotEmpty ? NetworkImage(url) : null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () {
            if (hasImage && imageProvider != null) {
              showModalBottomSheet(
                context: context,
                backgroundColor: Colors.white,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                ),
                builder: (ctx) => SafeArea(
                  child: Wrap(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.visibility_outlined),
                        title: const Text("View Image"),
                        onTap: () {
                          Navigator.pop(ctx);
                          _showImagePreview(context,
                              title: label, imageProvider: imageProvider);
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.edit_outlined),
                        title: const Text("Change Image"),
                        onTap: () {
                          Navigator.pop(ctx);
                          _showPickerOptions(type);
                        },
                      ),
                      ListTile(
                        leading:
                            const Icon(Icons.delete_outline, color: Colors.red),
                        title: const Text("Remove"),
                        onTap: () {
                          setState(() {
                            if (type == "front") {
                              _frontIdImage = null;
                              _frontIdUrl = null;
                            }
                            if (type == "back") {
                              _backIdImage = null;
                              _backIdUrl = null;
                            }
                          });
                          Navigator.pop(ctx);
                        },
                      ),
                    ],
                  ),
                ),
              );
            } else {
              _showPickerOptions(type);
            }
          },
          child: Container(
            width: double.infinity,
            height: 150,
            decoration: BoxDecoration(
              color: !hasImage ? Colors.grey.shade50 : null,
              border: !hasImage
                  ? Border.all(
                      color: error ? Colors.red.shade400 : Colors.grey.shade300,
                      width: 2,
                    )
                  : Border.all(
                      color: primary.withValues(alpha: 0.3),
                      width: 2,
                    ),
              borderRadius: BorderRadius.circular(12),
            ),
            clipBehavior: Clip.antiAlias,
            child: !hasImage
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_photo_alternate_outlined,
                        size: 44,
                        color:
                            error ? Colors.red.shade400 : Colors.grey.shade400,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Tap to upload',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  )
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      if (file != null)
                        Image.file(
                          File(file.path),
                          fit: BoxFit.cover,
                        )
                      else if (url != null && url.isNotEmpty)
                        Image.network(
                          url,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Center(
                            child: Icon(Icons.broken_image,
                                size: 36, color: Colors.grey),
                          ),
                        ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.6),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.edit,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
        if (error)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Upload the $label image',
              style: TextStyle(
                color: Colors.red.shade700,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
      ],
    );
  }

  Widget _photoSection(BuildContext context, Color primary, Color accent) {
    return Center(
      child: Column(
        children: [
          Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _profileImageError
                        ? Colors.red.shade400
                        : primary.withValues(alpha: 0.3),
                    width: 3,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: primary.withValues(alpha: 0.2),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: GestureDetector(
                  onTap: () {
                    final ImageProvider? imgProvider = _profileImage != null
                        ? FileImage(File(_profileImage!.path))
                        : (_profileImageUrl != null &&
                                _profileImageUrl!.isNotEmpty
                            ? NetworkImage(_profileImageUrl!)
                            : null);
                    if (imgProvider != null) {
                      _showImagePreview(context,
                          title: 'Profile Photo', imageProvider: imgProvider);
                    } else {
                      _showPickerOptions("profile");
                    }
                  },
                  child: CircleAvatar(
                    radius: 60,
                    backgroundImage: _profileImage != null
                        ? FileImage(File(_profileImage!.path))
                        : (_profileImageUrl != null &&
                                _profileImageUrl!.isNotEmpty
                            ? NetworkImage(_profileImageUrl!) as ImageProvider
                            : null),
                    backgroundColor: Colors.grey.shade200,
                    child: (_profileImage == null &&
                            (_profileImageUrl == null ||
                                _profileImageUrl!.isEmpty))
                        ? Icon(Icons.person,
                            size: 60, color: Colors.grey.shade400)
                        : null,
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: InkWell(
                  onTap: () => _showPickerOptions("profile"),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [primary, accent],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: primary.withValues(alpha: 0.4),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.camera_alt,
                        size: 20, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
          if (_profileImageError) const SizedBox(height: 8),
          if (_profileImageError)
            Text(
              'Profile photo is required',
              style: TextStyle(
                color: Colors.red.shade700,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
        ],
      ),
    );
  }

  Widget _nameField(Color primary) {
    return TextFormField(
      controller: nameController,
      onChanged: (val) {
        final formatted = _capitalizeEach(val);
        if (formatted != val) {
          final cursorPos = nameController.selection;
          nameController.value = TextEditingValue(
            text: formatted,
            selection: cursorPos.copyWith(
              baseOffset: formatted.length,
              extentOffset: formatted.length,
            ),
          );
        }
      },
      onEditingComplete: () {
        final formatted = _capitalizeEach(nameController.text);
        nameController.text = formatted;
      },
      textCapitalization: TextCapitalization.words,
      decoration: InputDecoration(
        labelText: "Full Name",
        prefixIcon: const Icon(Icons.person),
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
          return 'Full name is required';
        }
        return null;
      },
    );
  }

  Widget _emailField(Color primary) {
    return TextFormField(
      controller: emailController,
      keyboardType: TextInputType.emailAddress,
      decoration: InputDecoration(
        labelText: "Email ID",
        prefixIcon: const Icon(Icons.email_outlined),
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
          return 'Email is required';
        }
        if (!_isValidEmail(v.trim())) {
          return 'Enter a valid email';
        }
        return null;
      },
    );
  }

  Widget _localityField(Color primary) {
    return Obx(() {
      final loading = _loc.isSearching.value;
      final opts = _loc.suggestions;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Autocomplete<String>(
            optionsBuilder: (TextEditingValue tev) {
              final q = tev.text.trim();
              if (q.isEmpty) {
                return const Iterable<String>.empty();
              }
              return opts;
            },
            onSelected: (val) {
              AppLog.i('[UI] Locality selected → $val');
              localityController.text = val;
              _loc.onQueryChanged('');
            },
            fieldViewBuilder: (context, textCtrl, focusNode, onFieldSubmitted) {
              if (textCtrl.text != localityController.text) {
                textCtrl.text = localityController.text;
                textCtrl.selection = TextSelection.fromPosition(
                  TextPosition(offset: textCtrl.text.length),
                );
              }
              textCtrl.addListener(() {
                final q = textCtrl.text;
                if (localityController.text != q) {
                  localityController.text = q;
                }
                _loc.onQueryChanged(q);
              });

              return TextField(
                controller: textCtrl,
                focusNode: focusNode,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'Locality',
                  hintText: 'Type city/area…',
                  prefixIcon: const Icon(Icons.location_city),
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
                  suffixIcon: loading
                      ? const Padding(
                          padding: EdgeInsets.all(10),
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : const Icon(Icons.search),
                ),
                onSubmitted: (_) => onFieldSubmitted(),
              );
            },
            optionsViewBuilder: (context, onSelected, options) {
              final list = options.toList();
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
                    child: ListView.separated(
                      padding: EdgeInsets.zero,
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
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      );
    });
  }

  Widget _zipcodeRow(Color primary) {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: TextFormField(
            controller: pinCodeController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: "Zipcode",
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
              if (v.trim().length < 6) {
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

  Widget _idTypeField(BuildContext context, Color primary) {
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
          labelText: "ID Type",
          prefixIcon: const Icon(Icons.badge_outlined),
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
        key: ValueKey('id_type_$selectedIdType'),
        initialValue:
            const ["Aadhar", "Voter ID", "Passport"].contains(selectedIdType)
                ? selectedIdType
                : "Aadhar",
        items: const ["Aadhar", "Voter ID", "Passport"]
            .map((id) => DropdownMenuItem(value: id, child: Text(id)))
            .toList(),
        onChanged: (val) => setState(() => selectedIdType = val),
        validator: (v) {
          if (v == null || v.trim().isEmpty) {
            return 'ID Type is required';
          }
          return null;
        },
      ),
    );
  }
}
