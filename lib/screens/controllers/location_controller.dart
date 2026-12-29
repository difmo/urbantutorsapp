import 'package:get/get.dart';
import 'package:urbantutorsapp/services/location_service.dart';
import 'package:urbantutorsapp/utils/app_log.dart';

class LocationController extends GetxController {
  final _svc = LocationService();

  final isSearching = false.obs;
  final error = ''.obs;
  final suggestions = <String>[].obs;
  final keyword = ''.obs;

  // NEW: reactive location data
  final latitude = 0.0.obs;
  final longitude = 0.0.obs;
  final placeId = ''.obs;
  final address = ''.obs;

  int _request = 0;

  /// Suggestions for [text], searched once the user pauses typing. Returns
  /// nothing if they typed something else in the meantime.
  Future<List<String>> suggestionsFor(String text) async {
    final request = ++_request;
    final q = text.trim();
    keyword.value = q;
    if (q.isEmpty) {
      suggestions.clear();
      return const [];
    }
    await Future.delayed(const Duration(milliseconds: 400));
    if (request != _request) return const [];
    await _search(q);
    return request == _request ? suggestions.toList() : const [];
  }

  Future<void> _search(String q) async {
    isSearching.value = true;
    error.value = '';
    try {
      AppLog.i('[LOC] POST search → "$q"');
      final list = await _svc.searchLocations(q);
      suggestions.assignAll(list);
      AppLog.i('[LOC] results=${list.length}');
    } catch (e, st) {
      suggestions.clear();
      error.value = e.toString();
      AppLog.e('[LOC] search error', error: e, st: st);
    } finally {
      isSearching.value = false;
    }
  }
}
