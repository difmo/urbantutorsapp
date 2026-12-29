import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:urbantutorsapp/models/user_new_modal.dart';
import 'package:urbantutorsapp/services/api_service.dart';
import 'package:urbantutorsapp/utils/api_constants.dart';


class AuthService {
  static const noPushToken = 'STATIC_FB_TOKEN_ABC123';

  Future<Response> sendOtp(String mobile, {required String name, required int roleId}) async {
    return await ApiService.post(ApiConstants.sendOtp, FormData.fromMap({
      'mobile': mobile,
      'name': name,
      'role_id': roleId,
    }));
  }
Future<LoginResponse> verifyOtp({
  required String mobile,
  required String otp,
  required String name,
  required String roleId,
  required String? firebaseToken,
}) async {
  try {
    final Map<String, dynamic> data = {
      'mobile': mobile,
      'otp': otp,
      'role_id': roleId,
      // The API has always received a value here, so keep the old placeholder
      // when this device has no real push token.
      'firebase_token': (firebaseToken == null || firebaseToken.isEmpty)
          ? noPushToken
          : firebaseToken,
    };
    if (name.trim().isNotEmpty &&
        name.trim().toLowerCase() != 'user' &&
        name.trim().toLowerCase() != 'urban user') {
      data['name'] = name.trim();
    }
    final response = await ApiService.post(
      ApiConstants.verifyOtp,
      FormData.fromMap(data),
    );
    return LoginResponse.fromJson(response.data);
  } catch (e) {
    debugPrint("❌ Error in verifyOtp: $e");
    rethrow;
  }
}

}
