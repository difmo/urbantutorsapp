import 'package:flutter/foundation.dart';
import 'dart:convert';

import 'package:get/get.dart';
import 'package:urbantutorsapp/utils/notify.dart';
import 'package:urbantutorsapp/models/user_new_modal.dart';
import 'package:urbantutorsapp/services/api_exception.dart';
import 'package:urbantutorsapp/services/auth_service.dart';
import 'package:urbantutorsapp/utils/session.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';

class AuthController extends GetxController {
  final AuthService _authService = AuthService();

  var isLoading = false.obs;
  var token = ''.obs;
  var roleId = 0.obs;
  var lastOtp = ''.obs;

  /// Requests an OTP. Returns true when the server accepted the request;
  /// on failure the error is shown to the user and false is returned.
  Future<bool> sendOtp(String mobile,
      {required String name, required int roleId}) async {
    isLoading.value = true;
    try {
      final res =
          await _authService.sendOtp(mobile, name: name, roleId: roleId);
      final body = res.data;
      if (body is Map && body['success'] == true) {
        final serverOtp =
            body['data']?['otp_data']?['mobile_otp']?.toString() ??
                body['data']?['otp_data']?['email_otp']?.toString();
        if (serverOtp != null && serverOtp.isNotEmpty) {
          lastOtp.value = serverOtp;
        }
        return true;
      }
      notify(
          'Error',
          (body is Map ? body['message']?.toString() : null) ??
              'Could not send OTP. Please try again.');
      return false;
    } catch (e) {
      notify('Error', e.toString());
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> sendOtpForLogin(String mobile, {required int roleId}) =>
      sendOtp(mobile, name: '', roleId: roleId);

  void printJson(dynamic data) {
    const JsonEncoder encoder = JsonEncoder.withIndent('  ');
    final prettyJson = encoder.convert(data);
    debugPrint(prettyJson);
  }

  Future<LoginResponse> verifyOtp(String mobile, String otp, String name,
      String roleId, String? fbToken) async {
    isLoading.value = true;
    try {
      final otpToSend = otp.trim();

      LoginResponse? res;
      String? connectionError;
      try {
        res = await _authService.verifyOtp(
          mobile: mobile,
          otp: otpToSend,
          name: name,
          roleId: roleId,
          firebaseToken: fbToken,
        );
      } on ApiException catch (e) {
        connectionError = e.message;
      } catch (e) {
        debugPrint("verifyOtp backend error: $e");
      }

      if (res != null &&
          res.success &&
          res.data?.token != null &&
          res.data!.token!.trim().isNotEmpty) {
        final serverToken = res.data!.token!.trim();
        token.value = serverToken;
        int roleIdd = (res.data?.userData?.roles.isNotEmpty == true)
            ? res.data!.userData!.roles[0].roleId
            : (int.tryParse(roleId) ?? 2);
        int userId = res.data?.userData?.id ?? 1;
        final profileStatus = res.data?.userData?.profileStatus ?? 0;
        final serverName = res.data?.userData?.name;
        String userName;
        if (serverName != null &&
            serverName.trim().isNotEmpty &&
            serverName.trim().toLowerCase() != 'user' &&
            serverName.trim().toLowerCase() != 'urban user') {
          userName = serverName.trim();
        } else if (name.trim().isNotEmpty &&
            name.trim().toLowerCase() != 'user' &&
            name.trim().toLowerCase() != 'urban user') {
          userName = name.trim();
        } else {
          final stored = await StorageService.getUserName();
          if (stored != null &&
              stored.trim().isNotEmpty &&
              stored.trim().toLowerCase() != 'user' &&
              stored.trim().toLowerCase() != 'urban user') {
            userName = stored.trim();
          } else {
            userName = (serverName != null && serverName.trim().isNotEmpty)
                ? serverName.trim()
                : 'User';
          }
        }
        String phone = (res.data?.userData?.mobile != null &&
                res.data!.userData!.mobile.isNotEmpty)
            ? res.data!.userData!.mobile
            : mobile;

        await StorageService.saveUserSession(
          token: serverToken,
          roleId: roleIdd,
          profileStatus: profileStatus,
          userId: userId,
          userName: userName,
          userPhone: phone,
        );
        return res;
      }

      // Verification failed - do not allow unverified bypass
      return res ??
          LoginResponse(
            success: false,
            message: connectionError ??
                'OTP verification failed. Please check the code and try again.',
            connectionFailed: connectionError != null,
          );
    } finally {
      isLoading.value = false;
    }
  }

  /// ✅ Logout clears everything
  Future<void> logout() => Session.logout();
}
