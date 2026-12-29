final _emailPattern = RegExp(
    r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-zA-Z0-9-]+(\.[a-zA-Z0-9-]+)*\.[a-zA-Z]{2,}$");

bool isValidEmail(String? value) =>
    value != null && _emailPattern.hasMatch(value.trim());

/// The first real email address in [candidates], or null.
///
/// The server stores the mobile number in a new user's `email` column, so its
/// email fields can't be trusted to hold an email address.
String? firstValidEmail(Iterable<dynamic> candidates) {
  for (final c in candidates) {
    final s = c?.toString().trim();
    if (isValidEmail(s)) return s;
  }
  return null;
}

/// Form validator for a required email field.
String? validateEmail(String? value) {
  if (value == null || value.trim().isEmpty) return 'Email is required';
  return isValidEmail(value) ? null : 'Enter a valid email';
}
