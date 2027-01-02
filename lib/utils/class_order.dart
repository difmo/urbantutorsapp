import 'package:flutter/foundation.dart';

const _preSchool = ['playgroup', 'nursery', 'lkg', 'ukg', 'kg', 'prep'];

const _roman = [
  'i', 'ii', 'iii', 'iv', 'v', 'vi', //
  'vii', 'viii', 'ix', 'x', 'xi', 'xii',
];

/// Lowest class first: pre-school, 1st … 12th, then anything without a number.
int compareClassNames(String a, String b) {
  (int, int) rank(String name) {
    final n = name.toLowerCase();
    final pre = _preSchool.indexWhere(n.contains);
    if (pre != -1) return (0, pre);
    final number = RegExp(r'\d+').firstMatch(n);
    if (number != null) return (1, int.parse(number[0]!));
    // "Class X"
    final roman = _roman.indexWhere(n.split(RegExp(r'[^a-z]+')).contains);
    return roman != -1 ? (1, roman + 1) : (2, 0);
  }

  final ra = rank(a), rb = rank(b);
  if (ra.$1 != rb.$1) return ra.$1.compareTo(rb.$1);
  if (ra.$2 != rb.$2) return ra.$2.compareTo(rb.$2);
  return a.toLowerCase().compareTo(b.toLowerCase());
}

/// A to Z, ignoring capitals.
int compareSubjectNames(String a, String b) =>
    a.trim().toLowerCase().compareTo(b.trim().toLowerCase());

List<T> sortedByClass<T>(Iterable<T> items, String Function(T) name) =>
    _sorted(items, (a, b) => compareClassNames(name(a), name(b)));

List<T> sortedBySubject<T>(Iterable<T> items, String Function(T) name) =>
    _sorted(items, (a, b) => compareSubjectNames(name(a), name(b)));

// Keeps the original order of equal items ("10th" of two boards).
List<T> _sorted<T>(Iterable<T> items, int Function(T, T) compare) {
  final list = items.toList();
  mergeSort(list, compare: compare);
  return list;
}

/// Labels of the selected ids, in the order of [options] rather than the order
/// they were ticked. Ids missing from [options] follow, using [fallback].
List<String> labelsInOrder(
  List<int> selected,
  Map<int, String> options, {
  Map<int, String>? fallback,
}) =>
    [
      for (final e in options.entries)
        if (selected.contains(e.key)) e.value,
      ...sortedByClass(
          selected
              .where((id) => !options.containsKey(id))
              .map((id) => fallback?[id] ?? ''),
          (s) => s),
    ].where((s) => s.isNotEmpty).toList();
