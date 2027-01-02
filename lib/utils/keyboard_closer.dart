import 'package:flutter/widgets.dart';

/// Closes the keyboard for good when a dropdown, dialog or bottom sheet opens.
/// Otherwise the text field gets the focus back afterwards, and the keyboard
/// pops up again over the Save button.
class KeyboardCloser extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PopupRoute) FocusManager.instance.primaryFocus?.unfocus();
  }
}
