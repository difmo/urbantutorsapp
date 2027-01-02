import 'package:urbantutorsapp/models/lead__model.dart';
import 'package:urbantutorsapp/services/api_service.dart';
import 'package:urbantutorsapp/utils/api_constants.dart';
import 'package:urbantutorsapp/utils/app_log.dart';
import 'package:urbantutorsapp/utils/max_hits_store.dart';

class LeadService {
  Future<StudentLeadResponse> getLeads() async {
    try {
      final response = await ApiService.post(ApiConstants.leadServiceUrl, null);
      AppLog.s('Leads fetched successfully', name: 'LEAD');
      final body = response.data;
      if (body is Map && body['data'] is List) {
        await MaxHitsStore.fill(body['data'] as List);
      }
      return StudentLeadResponse.fromJson(body);
    } catch (e, st) {
      AppLog.e('Failed to fetch leads', name: 'LEAD', error: e, st: st);
      rethrow;
    }
  }
}

class StrorageHelper {
  static Future getToken() async {}
}
