import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Validates [key]'s form. If something is wrong, scrolls to the first problem
/// and says what to do, so Save never looks as if it did nothing.
bool checkForm(GlobalKey<FormState> key) {
  final invalid = key.currentState?.validateGranularly() ?? const {};
  if (invalid.isEmpty) return true;

  double top(FormFieldState<Object?> f) {
    final box = f.context.findRenderObject();
    return box is RenderBox && box.attached
        ? box.localToGlobal(Offset.zero).dy
        : double.infinity;
  }

  final first = invalid.reduce((a, b) => top(a) <= top(b) ? a : b);
  Scrollable.ensureVisible(first.context,
      alignment: 0.3, duration: const Duration(milliseconds: 300));
  Get.snackbar(
    'Please check the form',
    invalid.length == 1
        ? 'One field needs your attention. It is marked in red.'
        : '${invalid.length} fields need your attention. They are marked in red.',
    snackPosition: SnackPosition.BOTTOM,
    backgroundColor: Colors.redAccent,
    colorText: Colors.white,
  );
  return false;
}
