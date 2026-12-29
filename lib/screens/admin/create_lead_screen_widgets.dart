part of 'create_lead_screen.dart';

class RangeIntFormatter extends TextInputFormatter {
  final int min;
  final int max;
  const RangeIntFormatter({required this.min, required this.max});

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final txt = newValue.text;
    if (txt.isEmpty) return newValue; // allow clearing

    final v = int.tryParse(txt);
    if (v == null) {
      return oldValue; // reject non-numeric (shouldn't happen with digitsOnly)
    }

    int clamped = v;
    if (clamped < min) clamped = min;
    if (clamped > max) clamped = max;

    if (clamped.toString() != txt) {
      final t = clamped.toString();
      return TextEditingValue(
        text: t,
        selection: TextSelection.collapsed(offset: t.length),
      );
    }
    return newValue;
  }
}
