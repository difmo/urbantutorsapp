import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:urbantutorsapp/screens/controllers/location_controller.dart';

/// Locality box with suggestions from the server as the user types.
class LocalityField extends StatefulWidget {
  const LocalityField({
    super.key,
    required this.controller,
    required this.location,
    required this.decoration,
    this.validator,
    this.format,
    this.icon,
  });

  final TextEditingController controller;
  final LocationController location;

  /// Builds the decoration around the given suffix (spinner while searching).
  final InputDecoration Function(Widget? suffix) decoration;
  final FormFieldValidator<String>? validator;

  /// How a suggestion is written into the box, e.g. capitalised.
  final String Function(String)? format;

  /// Shown at the end of the box when not searching.
  final Widget? icon;

  @override
  State<LocalityField> createState() => _LocalityFieldState();
}

class _LocalityFieldState extends State<LocalityField> {
  final _focus = FocusNode();
  String? _picked;

  String _label(String s) => widget.format?.call(s) ?? s;

  @override
  void initState() {
    super.initState();
    // The controller is shared: drop another screen's leftover message.
    WidgetsBinding.instance
        .addPostFrameCallback((_) => widget.location.error.value = '');
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => RawAutocomplete<String>(
        textEditingController: widget.controller,
        focusNode: _focus,
        displayStringForOption: _label,
        // Text filled in from the profile, or just picked, needs no search.
        optionsBuilder: (value) => !_focus.hasFocus || value.text == _picked
            ? const <String>[]
            : widget.location.suggestionsFor(value.text),
        onSelected: (s) => _picked = _label(s),
        fieldViewBuilder: (_, ctrl, focus, onSubmitted) => Obx(() {
          final searching = widget.location.isSearching.value;
          final note = widget.location.error.value;
          return TextFormField(
            controller: ctrl,
            focusNode: focus,
            textCapitalization: TextCapitalization.words,
            decoration: widget
                .decoration(
                  searching
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : widget.icon,
                )
                .copyWith(
                  helperText: note.isEmpty ? null : note,
                  helperMaxLines: 2,
                ),
            validator: widget.validator,
            onFieldSubmitted: (_) => onSubmitted(),
          );
        }),
        optionsViewBuilder: (_, onSelected, options) => Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(12),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints:
                  BoxConstraints(maxHeight: 280, maxWidth: box.maxWidth),
              child: ListView.separated(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: options.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final option = options.elementAt(i);
                  return ListTile(
                    dense: true,
                    leading: const Icon(Icons.location_on_outlined, size: 20),
                    title: Text(_label(option)),
                    onTap: () => onSelected(option),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
