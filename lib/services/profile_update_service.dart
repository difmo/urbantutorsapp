import 'package:flutter/foundation.dart';
import 'package:urbantutorsapp/models/profile_modals/admin_profile_response_modal.dart';
import 'package:urbantutorsapp/models/profile_modals/student_profile_request_modal.dart';
import 'package:urbantutorsapp/models/profile_modals/student_profile_response_modal.dart';
import 'package:urbantutorsapp/models/profile_modals/student_update_response.dart';
import 'package:urbantutorsapp/models/profile_modals/tutor_profile_request_modal.dart';
import 'package:urbantutorsapp/models/profile_modals/tutor_response_modal.dart';
import 'package:urbantutorsapp/screens/controllers/masterdata_modal.dart';
import 'package:urbantutorsapp/services/api_service.dart';
import 'package:urbantutorsapp/utils/api_constants.dart';
import 'package:urbantutorsapp/utils/app_log.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';

class ProfileUpdateService {
  Future<MasterData> getMaterData() async {
    try {
      final response = await ApiService.get(
        ApiConstants.masterData,
      );
      AppLog.s('Master data fetched', name: 'PROFILE');
      return MasterData.fromJson(response.data);
    } catch (e, st) {
      AppLog.e('getMasterData failed', name: 'PROFILE', error: e, st: st);
      rethrow;
    }
  }

  Future<StudentProfileResponsdModal> getProfileForStudent(
      {String? token}) async {
    try {
      final authToken = token ?? await StorageService.getToken();
      if (authToken == null || authToken.trim().isEmpty) {
        throw const ApiException('Auth token missing. Please log in.');
      }
      final response = await ApiService.post(
        ApiConstants.userProfileFetch,
        null,
        token: authToken.trim(),
      );
      AppLog.s('Student profile fetched', name: 'PROFILE');
      return StudentProfileResponsdModal.fromJson(response.data);
    } catch (e, st) {
      AppLog.e('getProfileForStudent failed',
          name: 'PROFILE', error: e, st: st);
      rethrow;
    }
  }

  Future<AdminProfileResponseModel> getProfileForAdmin({String? token}) async {
    try {
      final authToken = token ?? await StorageService.getToken();
      if (authToken == null || authToken.trim().isEmpty) {
        throw const ApiException('Auth token missing. Please log in.');
      }
      final response = await ApiService.post(
        ApiConstants.userProfileFetch,
        null,
        token: authToken.trim(),
      );
      AppLog.s('Admin profile fetched', name: 'PROFILE');
      return AdminProfileResponseModel.fromJson(response.data);
    } catch (e, st) {
      AppLog.e('getProfileForAdmin failed', name: 'PROFILE', error: e, st: st);
      rethrow;
    }
  }

  Future<TutorProfileResponse> getProfileForTutor({String? token}) async {
    try {
      final authToken = token ?? await StorageService.getToken();
      if (authToken == null || authToken.trim().isEmpty) {
        throw const ApiException('Auth token missing. Please log in.');
      }
      final response = await ApiService.post(
        ApiConstants.userProfileFetch,
        null,
        token: authToken.trim(),
      );
      AppLog.s('Tutor profile fetched', name: 'PROFILE');
      return TutorProfileResponse.fromJson(response.data);
    } catch (e, st) {
      AppLog.e('getProfileForTutor failed', name: 'PROFILE', error: e, st: st);
      rethrow;
    }
  }

  /// ✅ Update profile (send data as FormData or JSON depending on API)
  Future<StudentUpdateResponse> updateProfileForStudent(
      StudentProfileUpdateRequest updateData) async {
    try {
      final response = await ApiService.post(
        ApiConfig.studentProfileUpdate,
        updateData.toJson(),
      );
      AppLog.s('Student profile updated', name: 'PROFILE');
      return StudentUpdateResponse.fromJson(response.data);
    } catch (e, st) {
      AppLog.e('updateProfileForStudent failed',
          name: 'PROFILE', error: e, st: st);
      rethrow;
    }
  }

  Future<StudentUpdateResponse> updateStudentProfile(dynamic updateData) async {
    try {
      final response = await ApiService.post(
        ApiConfig.studentProfileUpdate,
        updateData,
      );
      AppLog.s('Student profile updated', name: 'PROFILE');
      return StudentUpdateResponse.fromJson(response.data);
    } catch (e, st) {
      AppLog.e('updateStudentProfile failed',
          name: 'PROFILE', error: e, st: st);
      rethrow;
    }
  }

  Future<TutorProfileResponse> updateProfileForTutor(
      TutorProfileUpdateRequest updateData) async {
    try {
      final response = await ApiService.post(
        ApiConfig.teacherProfileUpdate,
        updateData,
      );
      AppLog.s('Tutor profile updated', name: 'PROFILE');
      return TutorProfileResponse.fromJson(response.data);
    } catch (e, st) {
      AppLog.e('updateProfileForTutor failed',
          name: 'PROFILE', error: e, st: st);
      rethrow;
    }
  }

  Future<TutorProfileResponse> updateTutorProfile(dynamic updateData) async {
    try {
      final response = await ApiService.postt(
          ApiConfig.teacherProfileUpdate, updateData,
          isJson: true);
      AppLog.s('Tutor profile updated', name: 'PROFILE');

      return TutorProfileResponse.fromJson(response.data);
    } catch (e, st) {
      AppLog.e('updateTutorProfile failed', name: 'PROFILE', error: e, st: st);
      rethrow;
    }
  }

// in ProfileUpdateService (or whatever service class you use)
// ProfileUpdateService (or wherever you call ApiService.post)
  /// Saves the agency profile, including a new logo.
  ///
  /// The server drops a base64 `agency_logo` (it only stores a path), but does
  /// turn a base64 `profile_picture` into a file. So a new logo is uploaded
  /// through that field first, then saved by its path with the real photo.
  Future<String?> updateAdminProfile(Map<String, dynamic> updateData) async {
    final logo = updateData['agency_logo']?.toString() ?? '';
    if (!logo.startsWith('data:image')) return _postAdminProfile(updateData);

    final photo = updateData['profile_picture'];
    final stored = (await getProfileForAdmin()).data;
    await _postAdminProfile({
      ...updateData,
      'profile_picture': logo,
      'agency_logo': stored?.agencyLogo ?? '',
    });
    String? path;
    Object? failure;
    try {
      path = (await getProfileForAdmin()).data?.profilePicture;
    } catch (e) {
      failure = e;
    }
    final uploaded = (path ?? '').isNotEmpty && path != stored?.profilePicture;
    final last = {
      ...updateData,
      'profile_picture': photo ?? '',
      'agency_logo': uploaded ? path! : stored?.agencyLogo ?? '',
    };
    String? message;
    try {
      message = await _postAdminProfile(last);
    } catch (_) {
      // Try once more: until this succeeds the logo sits in the photo's place.
      message = await _postAdminProfile(last);
    }
    if (!uploaded) {
      throw ApiException(
          'Your details were saved, but the logo could not be uploaded. '
          '${failure ?? 'Please try again.'}');
    }
    return message;
  }

  Future<String?> _postAdminProfile(Map<String, dynamic> updateData) async {
    try {
      final response =
          await ApiService.post(ApiConfig.tutorburoProfileUpdate, updateData);

      // Normalize response object:
      // - If ApiService.post returns a Map already, use it.
      // - If it returns a Response-like object (e.g., Dio), try .data
      dynamic raw = response;
      if (raw == null) {
        debugPrint("⚠️ updateAdminProfile: empty response");
        return null;
      }
      if (raw is! Map<String, dynamic>) {
        // try .data
        if (raw is Map) {
          raw = Map<String, dynamic>.from(raw);
        } else if ((raw).data != null) {
          raw = raw.data;
        }
      }

      if (raw is! Map<String, dynamic>) {
        debugPrint(
            "updateAdminProfile: unexpected response type: ${raw.runtimeType}");
        return null;
      }

      // Expected shape: { "success": true, "data": 1, "message": "Tutor Bureau Profile Updated Successfully." }
      final bool success = raw['success'] == true ||
          raw['success'] == 200 ||
          raw['success'] == 'true';
      final String? message = raw['message']?.toString();

      debugPrint("updateAdminProfile: success=$success message=$message");

      if (!success) throw ApiException(message ?? 'Update failed');
      return message ?? 'Updated successfully';
    } catch (e, st) {
      debugPrint(
          "❌ Error in updateAdminProfile (from ProfileUpdateService): $e\n$st");
      rethrow;
    }
  }

  Future<TutorProfileResponse> updateAdminProfileVerifiy(
      dynamic updateData) async {
    try {
      final response = await ApiService.post(
        ApiConfig.tutorburoProfileVerify,
        updateData,
      );
      AppLog.s('Admin profile verified', name: 'PROFILE');
      return TutorProfileResponse.fromJson(response.data);
    } catch (e, st) {
      AppLog.e('updateAdminProfileVerifiy failed',
          name: 'PROFILE', error: e, st: st);
      rethrow;
    }
  }
}
