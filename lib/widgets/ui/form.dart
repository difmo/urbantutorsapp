import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:urbantutorsapp/theme/theme_constants.dart';
import 'package:urbantutorsapp/utils/session.dart';

import 'account_drawer.dart' show confirmLogout;
import 'auth_page.dart' show SubmitButton;
import 'basics.dart';
import 'page_bar.dart';
import 'states.dart';

/// A page made of form sections, with its main action fixed at the bottom.
class FormPage extends StatelessWidget {
  const FormPage({
    super.key,
    required this.title,
    required this.formKey,
    required this.children,
    required this.action,
    required this.onAction,
    this.busy = false,
    this.loading = false,
    this.actions = const [],
  });

  final String title;
  final GlobalKey<FormState> formKey;
  final List<Widget> children;
  final String action;
  final VoidCallback onAction;
  final bool busy;

  /// Shows placeholders until the saved details arrive.
  final bool loading;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PageBar(title, actions: [
        ...actions,
        // A first-time form has no page to go back to.
        if (!Navigator.canPop(context))
          TextButton(
            onPressed: () async {
              if (await confirmLogout(context)) Session.logout();
            },
            child: const Text('Log out'),
          ),
      ]),
      bottomNavigationBar: ActionBar(
        child: SubmitButton(action,
            busy: busy, onPressed: loading ? null : onAction),
      ),
      body: loading
          ? const LoadingList()
          : AbsorbPointer(
              absorbing: busy,
              child: PageWidth(
                child: Form(
                  key: formKey,
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: children,
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

/// A titled group of fields with even spacing.
class FormSection extends StatelessWidget {
  const FormSection(this.title, {super.key, this.note, required this.children});

  final String title;
  final String? note;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeading(title, padding: EdgeInsets.zero),
          if (note != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(note!, style: Theme.of(context).textTheme.bodySmall),
            ),
          for (final child in children) ...[const SizedBox(height: 14), child],
        ],
      ),
    );
  }
}

String? _required(String? v) =>
    (v ?? '').trim().isEmpty ? 'This is required' : null;

String? validatePhone(String? v) =>
    RegExp(r'^\d{10}$').hasMatch((v ?? '').trim())
        ? null
        : 'Enter a 10-digit number';

String? validatePincode(String? v) =>
    RegExp(r'^\d{6}$').hasMatch((v ?? '').trim())
        ? null
        : 'Enter a 6-digit pincode';

class AppField extends StatelessWidget {
  const AppField(
    this.label,
    this.controller, {
    super.key,
    this.hint,
    this.helper,
    this.prefix,
    this.keyboard = TextInputType.text,
    this.digits,
    this.formatters = const [],
    this.capitals = TextCapitalization.words,
    this.optional = false,
    this.validator,
    this.lines = 1,
  });

  /// A 10-digit phone number.
  const AppField.phone(String label, TextEditingController controller,
      {Key? key})
      : this(label, controller,
            key: key,
            keyboard: TextInputType.phone,
            digits: 10,
            validator: validatePhone);

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? helper;
  final String? prefix;
  final TextInputType keyboard;

  /// Only digits are accepted, at most this many.
  final int? digits;
  final List<TextInputFormatter> formatters;
  final TextCapitalization capitals;

  /// Without a [validator], a field must be filled unless it is optional.
  final bool optional;
  final FormFieldValidator<String>? validator;
  final int lines;

  @override
  Widget build(BuildContext context) {
    final words = keyboard == TextInputType.text;
    return TextFormField(
      controller: controller,
      keyboardType: lines > 1 ? TextInputType.multiline : keyboard,
      textCapitalization: words ? capitals : TextCapitalization.none,
      autocorrect: words,
      minLines: lines,
      maxLines: lines > 1 ? lines + 3 : 1,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      textInputAction: lines > 1 ? null : TextInputAction.next,
      inputFormatters: [
        if (digits != null) ...[
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(digits),
        ],
        ...formatters,
      ],
      validator: validator ?? (optional ? null : _required),
      decoration: InputDecoration(
        labelText: optional ? '$label (optional)' : label,
        hintText: hint,
        helperText: helper,
        helperMaxLines: 2,
        prefixText: prefix,
        alignLabelWithHint: lines > 1,
      ),
    );
  }
}

/// Small spinner for the end of a field.
class FieldSpinner extends StatelessWidget {
  const FieldSpinner({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.all(14),
        child: SizedBox.square(
            dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
      );
}

/// Choose one of [options] (value → label) from a menu.
class AppSelect<T extends Object> extends StatelessWidget {
  const AppSelect(
    this.label, {
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.busy = false,
    this.optional = false,
    this.waitingFor,
    this.validator,
  });

  final String label;

  /// Ignored when it isn't one of [options], as menus can't show it.
  final T? value;
  final Map<T, String> options;
  final ValueChanged<T?> onChanged;
  final bool busy;
  final bool optional;

  /// What has to be chosen first; the field is off until then.
  final String? waitingFor;
  final FormFieldValidator<T>? validator;

  @override
  Widget build(BuildContext context) {
    final current = options.containsKey(value) ? value : null;
    final off = waitingFor != null || busy;
    return DropdownButtonFormField<T>(
      // The field keeps its own copy of the value; start over when ours moves.
      key: ValueKey('$label $current'),
      initialValue: current,
      isExpanded: true,
      menuMaxHeight: 360,
      style: Theme.of(context).textTheme.bodyLarge,
      icon: busy
          ? const SizedBox.square(
              dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.keyboard_arrow_down),
      autovalidateMode: AutovalidateMode.onUserInteraction,
      decoration: InputDecoration(
        labelText: optional ? '$label (optional)' : label,
        helperText: waitingFor == null ? null : 'Choose $waitingFor first',
      ),
      items: [
        for (final o in options.entries)
          DropdownMenuItem(
            value: o.key,
            child: Text(o.value, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: off ? null : onChanged,
      validator: validator ??
          (optional
              ? null
              : (v) =>
                  v == null ? 'Please choose a ${label.toLowerCase()}' : null),
    );
  }
}

/// Choose one of a few options, all visible.
class AppChoice extends StatelessWidget {
  const AppChoice(this.label,
      {super.key,
      required this.value,
      required this.options,
      required this.onChanged,
      this.names = const {}});

  final String label;
  final String? value;
  final List<String> options;
  final Map<String, String> names;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return FormField<String>(
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: (_) =>
          value == null ? 'Please choose a ${label.toLowerCase()}' : null,
      builder: (field) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: text.bodyMedium!.copyWith(color: AppColors.textMuted)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final o in options)
                ChoiceChip(
                  label: Text(names[o] ?? o),
                  selected: o == value,
                  onSelected: (_) {
                    onChanged(o);
                    field.didChange(o);
                  },
                ),
            ],
          ),
          if (field.hasError)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(field.errorText!,
                  style: text.bodySmall!.copyWith(color: AppColors.danger)),
            ),
        ],
      ),
    );
  }
}

/// Several chosen things shown as chips; tapping opens the list.
class MultiSelectField extends StatelessWidget {
  const MultiSelectField(this.label,
      {super.key,
      required this.names,
      required this.onTap,
      this.busy = false,
      this.error});

  final String label;
  final List<String> names;
  final VoidCallback onTap;
  final bool busy;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return InkWell(
      onTap: busy ? null : onTap,
      borderRadius: BorderRadius.circular(AppRadius.control),
      child: InputDecorator(
        isEmpty: names.isEmpty,
        decoration: InputDecoration(
          labelText: label,
          errorText: error,
          suffixIcon: busy
              ? const FieldSpinner()
              : const Icon(Icons.keyboard_arrow_down),
        ),
        child: names.isEmpty
            ? const SizedBox(height: 20)
            : Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final n in names)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(6)),
                      child: Text(n,
                          style: text.labelLarge!.copyWith(
                              fontSize: 13, color: AppColors.primaryColor)),
                    ),
                ],
              ),
      ),
    );
  }
}

class OptionInt {
  final int id;
  final String label;
  const OptionInt(this.id, this.label);
}

/// Lets the user tick several of [options]. Null when closed without Apply.
Future<List<int>?> showMultiSelect(
  BuildContext context, {
  required String title,
  required List<OptionInt> options,
  required List<int> initial,
}) =>
    showModalBottomSheet<List<int>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) =>
          _MultiSelectSheet(title: title, options: options, initial: initial),
    );

class _MultiSelectSheet extends StatefulWidget {
  const _MultiSelectSheet(
      {required this.title, required this.options, required this.initial});
  final String title;
  final List<OptionInt> options;
  final List<int> initial;

  @override
  State<_MultiSelectSheet> createState() => _MultiSelectSheetState();
}

class _MultiSelectSheetState extends State<_MultiSelectSheet> {
  late final Set<int> _chosen = {...widget.initial};
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final all = widget.options;
    final shown = all
        .where((o) => o.label.toLowerCase().contains(_query.toLowerCase()))
        .toList();
    final allOn = all.isNotEmpty && all.every((o) => _chosen.contains(o.id));
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: .75,
        child: Column(
          children: [
            SectionHeading(
              widget.title,
              padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
              action: all.isEmpty ? null : (allOn ? 'Clear all' : 'Select all'),
              onAction: () => setState(() => allOn
                  ? _chosen.clear()
                  : _chosen.addAll(all.map((o) => o.id))),
            ),
            if (all.length > 10)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v.trim()),
                  decoration: const InputDecoration(
                      hintText: 'Search',
                      prefixIcon: Icon(Icons.search, size: 22)),
                ),
              ),
            Expanded(
              child: shown.isEmpty
                  ? MessageView(
                      icon: Icons.search_off,
                      title: all.isEmpty ? 'Nothing to choose yet' : 'No match')
                  : ListView.builder(
                      itemCount: shown.length,
                      itemBuilder: (_, i) => CheckboxListTile(
                        title: Text(shown[i].label),
                        value: _chosen.contains(shown[i].id),
                        onChanged: (on) => setState(() => on == true
                            ? _chosen.add(shown[i].id)
                            : _chosen.remove(shown[i].id)),
                      ),
                    ),
            ),
            ActionBar(
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context, _chosen.toList()),
                child: Text(_chosen.isEmpty
                    ? 'Apply'
                    : 'Apply (${_chosen.length} selected)'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Round photo with a button to change it.
class PhotoField extends StatelessWidget {
  const PhotoField(
      {super.key,
      required this.image,
      required this.name,
      required this.onTap,
      this.icon,
      this.label = 'photo',
      this.error});

  final ImageProvider? image;

  /// Its first letter is shown when there is no photo.
  final String name;

  /// Shown instead of the letter.
  final IconData? icon;
  final String label;
  final VoidCallback onTap;
  final String? error;

  @override
  Widget build(BuildContext context) {
    const size = 88.0;
    final empty = icon == null
        ? AppAvatar(name: name, size: size)
        : ColoredBox(
            color: AppColors.primarySoft,
            child: Icon(icon, size: 34, color: AppColors.primaryColor));
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: ClipOval(
            child: SizedBox.square(
              dimension: size,
              child: image == null
                  ? empty
                  : Image(
                      image: image!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => empty),
            ),
          ),
        ),
        TextButton(
          onPressed: onTap,
          child: Text('${image == null ? 'Add' : 'Change'} $label',
              textAlign: TextAlign.center),
        ),
        if (error != null)
          Text(error!,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall!
                  .copyWith(color: AppColors.danger)),
      ],
    );
  }
}

/// Box for a photo of an ID card.
class IdPhotoField extends StatelessWidget {
  const IdPhotoField(this.label,
      {super.key, required this.image, required this.onTap, this.error});

  final String label;
  final ImageProvider? image;
  final VoidCallback onTap;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.control),
      side: BorderSide(
          color: error == null ? AppColors.fieldBorder : AppColors.danger),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          button: true,
          label: '$label, ${image == null ? 'add photo' : 'change photo'}',
          excludeSemantics: true,
          child: Material(
            color: AppColors.surface,
            shape: shape,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: AspectRatio(
                aspectRatio: 1.5,
                child: image == null
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.add_a_photo_outlined,
                              color: AppColors.primaryColor),
                          const SizedBox(height: 6),
                          Flexible(
                            child: Text(label,
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                                style: text.titleSmall),
                          ),
                        ],
                      )
                    : Image(
                        image: image!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(
                            Icons.broken_image_outlined,
                            color: AppColors.textFaint)),
              ),
            ),
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(error!,
                style: text.bodySmall!.copyWith(color: AppColors.danger)),
          ),
      ],
    );
  }
}

/// Fills the address from the phone's position.
class UseLocationButton extends StatelessWidget {
  const UseLocationButton(
      {super.key, required this.busy, required this.onPressed});
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: busy ? null : onPressed,
          icon: busy
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.my_location, size: 20),
          label: Text(busy ? 'Finding you…' : 'Use my current location'),
        ),
      );
}

const indianStates = <String>[
  'Andhra Pradesh',
  'Arunachal Pradesh',
  'Assam',
  'Bihar',
  'Chhattisgarh',
  'Delhi',
  'Goa',
  'Gujarat',
  'Haryana',
  'Himachal Pradesh',
  'Jharkhand',
  'Karnataka',
  'Kerala',
  'Madhya Pradesh',
  'Maharashtra',
  'Manipur',
  'Meghalaya',
  'Mizoram',
  'Nagaland',
  'Odisha',
  'Punjab',
  'Rajasthan',
  'Sikkim',
  'Tamil Nadu',
  'Telangana',
  'Tripura',
  'Uttar Pradesh',
  'Uttarakhand',
  'West Bengal',
];

/// Options that are shown exactly as they are saved.
Map<String, String> sameLabels(List<String> values) =>
    {for (final v in values) v: v};
