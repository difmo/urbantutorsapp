import 'package:flutter/foundation.dart';
import 'package:urbantutorsapp/services/lead_meta_service.dart';

/// The classes offered by a set of boards, and the subjects offered by a set of
/// those classes.
///
/// On the server a class id belongs to exactly one board and a subject id to
/// exactly one class ("Maths" for 9th and "Maths" for 10th have different ids),
/// so the catalog is what decides which selections go together.
class TeachingCatalog {
  TeachingCatalog({
    required Iterable<int> boardIds,
    required Iterable<int> classIds,
    required this.classes,
    required this.subjects,
  })  : boardIds = boardIds.toSet(),
        classIds = classIds.toSet();

  /// The selection this catalog was loaded for.
  final Set<int> boardIds;
  final Set<int> classIds;

  final List<LeadClass> classes;
  final List<LeadSubject> subjects;

  /// Removes classes that don't belong to the selected boards, and subjects
  /// that don't belong to the selected classes. Does nothing if the selection
  /// has changed since the catalog was loaded.
  void prune({
    required List<int> selectedBoards,
    required List<int> selectedClasses,
    required List<int> selectedSubjects,
  }) {
    if (!setEquals(selectedBoards.toSet(), boardIds) ||
        !setEquals(selectedClasses.toSet(), classIds)) {
      return;
    }
    final validClasses = classes.map((c) => c.classId).toSet();
    selectedClasses.removeWhere((id) => !validClasses.contains(id));
    final validSubjects = subjects
        .where((s) => selectedClasses.contains(s.classId))
        .map((s) => s.subjectId)
        .toSet();
    selectedSubjects.removeWhere((id) => !validSubjects.contains(id));
  }

  /// Selected boards for which no class is selected.
  List<int> boardsWithoutClass(List<int> selectedClasses) {
    final covered = classes
        .where((c) => selectedClasses.contains(c.classId))
        .map((c) => c.boardId)
        .toSet();
    return boardIds.where((b) => !covered.contains(b)).toList();
  }

  /// Labels of the selected classes that have no selected subject.
  List<String> classesWithoutSubject(
    List<int> selectedClasses,
    List<int> selectedSubjects, {
    required Map<int, String> boardNames,
  }) {
    final covered = subjects
        .where((s) => selectedSubjects.contains(s.subjectId))
        .map((s) => s.classId)
        .toSet();
    final labels = classLabels(classes,
        boardNames: boardNames, showBoard: boardIds.length > 1);
    return [
      for (final id in selectedClasses)
        if (!covered.contains(id) && labels[id] != null) labels[id]!,
    ];
  }

  /// One `teaching_details` row per selected subject, carrying the class and
  /// board that subject really belongs to. A class with no selected subject
  /// gets a single row without a subject.
  List<Map<String, dynamic>> toTeachingDetails({
    required Object userId,
    required List<int> selectedClasses,
    required List<int> selectedSubjects,
    required Map<int, String> boardNames,
  }) {
    final rows = <Map<String, dynamic>>[];
    for (final c in classes) {
      if (!selectedClasses.contains(c.classId)) continue;
      final boardName = boardNames[c.boardId] ?? '';
      final base = <String, dynamic>{
        'user_id': userId,
        'teacher_id': userId,
        'tutor_id': userId,
        'board_id': c.boardId,
        'boardId': c.boardId,
        'board_name': boardName,
        'boardName': boardName,
        'board_label': boardName,
        'class_id': c.classId,
        'classId': c.classId,
        'course_id': c.classId,
        'courseId': c.classId,
        'class_name': c.className,
        'className': c.className,
        'course_name': c.className,
        'courseName': c.className,
        'status': 1,
        'is_verify': 1,
      };
      final own = subjects
          .where((s) =>
              s.classId == c.classId && selectedSubjects.contains(s.subjectId))
          .toList();
      if (own.isEmpty) {
        rows.add(base);
        continue;
      }
      final names = own.map((s) => s.subjectName.trim()).toList();
      for (final s in own) {
        final name = s.subjectName.trim();
        rows.add({
          ...base,
          'subject_id': s.subjectId,
          'subjectId': s.subjectId,
          'subject_name': name,
          'subjectName': name,
          'subjectname': name,
          'name': name,
          // The other subjects taught in this same class.
          'all_subjects': names.join(', '),
          'subject_names': names,
          'subject_ids': own.map((s) => s.subjectId).join(','),
          'subjects': names.join(', '),
        });
      }
    }
    return rows;
  }
}

/// One id per `teaching_details` row, repeats included. The server ignores the
/// rows themselves and pairs board_id[i], class_id[i] and subject_id[i], so the
/// three lists must line up; lists of unique ids get paired wrongly and cut off.
List<int> rowIds(List<Map<String, dynamic>> rows, String key) =>
    [for (final r in rows) if (r[key] is int) r[key] as int];

/// Class names by id. The board is added when several boards are selected, as
/// each has its own "10th".
Map<int, String> classLabels(
  Iterable<LeadClass> classes, {
  required Map<int, String> boardNames,
  required bool showBoard,
}) =>
    {
      for (final c in classes)
        c.classId: showBoard && (boardNames[c.boardId] ?? '').isNotEmpty
            ? '${c.className} - ${boardNames[c.boardId]}'
            : c.className,
    };

/// Subject names by id, always with their class, e.g. "Maths (10th)": each class
/// has its own "Maths".
Map<int, String> subjectLabels(
  Iterable<LeadSubject> subjects, {
  required Map<int, String> classLabels,
}) =>
    {
      for (final s in subjects)
        if (s.subjectName.trim().isNotEmpty)
          s.subjectId: (classLabels[s.classId] ?? '').isNotEmpty
              ? '${s.subjectName.trim()} (${classLabels[s.classId]})'
              : s.subjectName.trim(),
    };
