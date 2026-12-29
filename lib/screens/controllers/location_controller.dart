import 'package:geocoding/geocoding.dart';
import 'package:get/get.dart';
import 'package:urbantutorsapp/services/location_service.dart';
import 'package:urbantutorsapp/utils/app_log.dart';

class LocationController extends GetxController {
  LocationController({Future<List<String>> Function(String)? deviceSearch})
      : _deviceSearch = deviceSearch ?? _searchOnDevice;

  final _svc = LocationService();

  /// Backup used when the server's place search fails or finds nothing.
  final Future<List<String>> Function(String) _deviceSearch;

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
    error.value = '';
    // One or two letters match too much to be useful.
    if (q.length < 3) {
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
    try {
      var list = await _trySearch('server', _svc.searchLocations, q);
      if (list.isEmpty) list = await _trySearch('device', _deviceSearch, q);
      if (q != keyword.value) return; // the user typed on meanwhile
      suggestions.assignAll(list);
      if (list.isEmpty) {
        error.value = 'No suggestions found. You can type your area yourself.';
      }
    } finally {
      isSearching.value = false;
    }
  }

  Future<List<String>> _trySearch(String source,
      Future<List<String>> Function(String) search, String q) async {
    try {
      return await search(q);
    } catch (e) {
      AppLog.i('[LOC] $source search failed: $e');
      return const [];
    }
  }

  /// Looks [q] up with the phone's own geocoder.
  static Future<List<String>> _searchOnDevice(String q) async {
    const limit = Duration(seconds: 8);
    final found = await locationFromAddress(q).timeout(limit);
    final names = <String>{};
    for (final spot in found.take(3)) {
      final marks =
          await placemarkFromCoordinates(spot.latitude, spot.longitude)
              .timeout(limit);
      if (marks.isEmpty) continue;
      final m = marks.first;
      final parts = {m.subLocality, m.locality, m.administrativeArea}
          .whereType<String>()
          .where((p) => p.trim().isNotEmpty);
      if (parts.isNotEmpty) names.add(parts.join(', '));
    }
    return names.toList();
  }
}
