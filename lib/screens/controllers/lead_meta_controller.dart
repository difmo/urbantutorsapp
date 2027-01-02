import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:urbantutorsapp/services/lead_meta_service.dart';
import 'package:urbantutorsapp/utils/class_order.dart';
import 'package:urbantutorsapp/utils/teaching_catalog.dart';

class LeadMetaController extends GetxController {
  final LeadMetaService _service = LeadMetaService();

  final classes = <LeadClass>[].obs;
  final subjects = <LeadSubject>[].obs;
  final chapters = <LeadChapter>[].obs;
  final chapterDetails = <ChapterDetail>[].obs;

  final isFetchingClasses = false.obs;
  final isFetchingSubjects = false.obs;
  final isFetchingChapters = false.obs;
  final isFetchingChapterDetails = false.obs;
  final error = ''.obs;

  // Only the latest request may publish its result: a slow response for a
  // previously selected board or class must not replace the current list.
  int _classesRequest = 0;
  int _subjectsRequest = 0;

  // The server answers parallel requests with HTTP 500, so catalogs are loaded
  // one after another.
  Future<void> _catalogQueue = Future.value();

  Future<void> loadClasses(int boardId) async {
    if (boardId <= 0) return;
    final request = ++_classesRequest;
    try {
      error.value = '';
      isFetchingClasses.value = true;
      final list = await _service.getClassesByBoard(boardId);
      if (request == _classesRequest) classes.assignAll(list);
    } catch (e) {
      if (request == _classesRequest) {
        classes.clear();
        error.value = e.toString();
      }
    } finally {
      if (request == _classesRequest) isFetchingClasses.value = false;
    }
  }

  /// Loads the classes of [boardIds] and the subjects of [classIds] into
  /// [classes] and [subjects]. Returns null if anything could not be loaded.
  Future<TeachingCatalog?> loadTeachingCatalog({
    required List<int> boardIds,
    required List<int> classIds,
  }) {
    // Copied now: the caller's lists may change while this load is waiting.
    final boards = boardIds.toSet();
    final wanted = classIds.toSet();
    final load = _catalogQueue.then((_) => _loadCatalog(boards, wanted));
    _catalogQueue = load;
    return load;
  }

  Future<TeachingCatalog?> _loadCatalog(
      Set<int> boards, Set<int> wanted) async {
    final classesRequest = ++_classesRequest;
    final subjectsRequest = ++_subjectsRequest;
    try {
      error.value = '';
      isFetchingClasses.value = true;
      isFetchingSubjects.value = true;
      final found = <LeadClass>[];
      for (final b in boards) {
        found.addAll(await _service.getClassesByBoard(b));
      }
      // Across boards too: 9th - CBSE, 9th - ICSE, 10th - CBSE …
      final loadedClasses = sortedByClass(found, (c) => c.className);
      final loadedSubjects = await _service.getSubjectsForClasses(
          loadedClasses.where((c) => wanted.contains(c.classId)));
      if (classesRequest == _classesRequest) classes.assignAll(loadedClasses);
      if (subjectsRequest == _subjectsRequest) {
        subjects.assignAll(loadedSubjects);
      }
      return TeachingCatalog(
        boardIds: boards,
        classIds: wanted,
        classes: loadedClasses,
        subjects: loadedSubjects,
      );
    } catch (e) {
      debugPrint('Failed to load classes/subjects: $e');
      error.value = e.toString();
      return null;
    } finally {
      if (classesRequest == _classesRequest) isFetchingClasses.value = false;
      if (subjectsRequest == _subjectsRequest) isFetchingSubjects.value = false;
    }
  }

  Future<void> loadSubjects(
      {required int classId, required int boardId}) async {
    final request = ++_subjectsRequest;
    try {
      error.value = '';
      isFetchingSubjects.value = true;
      subjects.clear();
      final list = await _service.getSubjectsByClassAndBoard(
          classId: classId, boardId: boardId);
      if (request == _subjectsRequest) subjects.assignAll(list);
    } catch (e) {
      if (request == _subjectsRequest) error.value = e.toString();
    } finally {
      if (request == _subjectsRequest) isFetchingSubjects.value = false;
    }
  }

  /// The subject to save for a class: [currentId] if the class has it,
  /// otherwise the class's subject called [name], otherwise null.
  /// Throws if the class's subjects can't be loaded.
  Future<int?> subjectForClass({
    required int boardId,
    required int classId,
    required int currentId,
    required String name,
  }) async {
    final list = await _service.getSubjectsByClassAndBoard(
        classId: classId, boardId: boardId);
    if (list.any((s) => s.subjectId == currentId)) return currentId;
    final wanted = name.trim().toLowerCase();
    if (wanted.isEmpty) return null;
    return list
        .firstWhereOrNull((s) => s.subjectName.trim().toLowerCase() == wanted)
        ?.subjectId;
  }

  Future<void> loadChapters(
      {required int subjectId, required String type}) async {
    try {
      error.value = '';
      isFetchingChapters.value = true;
      chapters.clear();
      chapters.assignAll(await _service.getChaptersBySubject(
          subjectId: subjectId, type: type));
      debugPrint('Fetched chapters: ${chapters.toList()}');
    } catch (e) {
      error.value = e.toString();
    } finally {
      isFetchingChapters.value = false;
    }
  }
}
