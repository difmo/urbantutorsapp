import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'package:urbantutorsapp/models/grabbed_lead_model.dart';
import 'package:urbantutorsapp/models/tutor_lead.dart';
import 'package:urbantutorsapp/services/api_service.dart';
import 'package:urbantutorsapp/utils/api_constants.dart';

class LeadsViewService {
  Future<List<TutorLead>> fetchLeads() async {
    final res = await ApiService.post(ApiConstants.leadsViewUrl, FormData());
    debugPrint("Fetching leads...${res.data}");
    final data = res.data;
    if (data is Map && data['success'] == true) {
      final List list = data['data'] ?? [];

      return list.map((e) => TutorLead.fromJson(e)).toList();
    }
    throw ApiException((data is Map ? data['message']?.toString() : null) ?? 'Failed to fetch leads');
  }

  /// Returns response map from server (contains message and data)
  Future<dynamic> grabLead({
    required String userId,
    required String leadId,
  }) async {
    final res = await ApiService.post(
      ApiConstants.grabLead,
      FormData.fromMap({'user_id': userId, 'lead_id': leadId}),
    );
    debugPrint("Grabbing lead...${res.data}");
    final data = res.data;
    if (data is Map && data['success'] == true) {
      return data;
    }
    throw ApiException((data is Map ? data['message']?.toString() : null) ?? 'Failed to grab lead');
  }

  Future<List<GrabLead>> grabLeadList(String userId) async {
    final res = await ApiService.post(
      ApiConstants.grabLeadView,
      FormData.fromMap({'user_id': userId}),
    );
    final data = res.data;
    if (data is Map && data['success'] == true) {
      final List list = data['data'] ?? [];
      return list.map((e) => GrabLead.fromJson(e)).toList();
    }
    throw ApiException((data is Map ? data['message']?.toString() : null) ?? 'Failed to fetch grabbed leads');
  }

  Future<List<TutorLead>> declinedLeadList(String userId) async {
    final res = await ApiService.post(
      ApiConstants.grabLeadDeclineView,
      FormData.fromMap({'user_id': userId}),
    );
    final data = res.data;
    if (data is Map && data['success'] == true) {
      final List list = data['data'] ?? [];
      return list.map((e) => TutorLead.fromJson(e)).toList();
    }
    throw ApiException((data is Map ? data['message']?.toString() : null) ?? 'Failed to fetch declined leads');
  }

  /// Decline a grabbed lead – returns message
  Future<String> declineLead({
    required String userId,
    required String grabLeadId,
    required String remark,
  }) async {
    debugPrint("Declining lead...$userId, $grabLeadId, $remark");
    final res = await ApiService.post(
      ApiConstants.grabLeadDecline,
      FormData.fromMap({
        'user_id': userId,
        'grab_lead_id': grabLeadId,
        'remark': remark,
      }),
    );
    debugPrint("Declining lead...${res.data}");
    final data = res.data;
    if (data is Map && data['success'] == true) {
      return (data['message'] ?? 'Lead declined').toString();
    }
    throw ApiException((data is Map ? data['message']?.toString() : null) ?? 'Failed to decline lead');
  }
}
