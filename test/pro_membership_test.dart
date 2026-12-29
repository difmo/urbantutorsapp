import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:urbantutorsapp/screens/tutor/get_pro_membership.dart';
import 'package:urbantutorsapp/screens/tutor/pro_offer.dart';
import 'package:urbantutorsapp/services/api_service.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';

/// The live server's reply for a tutor who has never bought Pro.
class _NoMembership implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions options,
          Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async =>
      ResponseBody.fromString(
          jsonEncode({
            'success': false,
            'message': 'Teacher Pro Membership View not Found.',
          }),
          400,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType]
          });

  @override
  void close({bool force = false}) {}
}

void main() {
  testWidgets('a tutor without Pro sees the offer, not an error',
      (tester) async {
    StorageService.resetCache();
    SharedPreferences.setMockInitialValues(
        {'auth_token': 'tok', 'role_id': 2, 'user_id': '7'});
    ApiService.dio.httpClientAdapter = _NoMembership();
    await tester.pumpWidget(const GetMaterialApp(home: GetProMembership()));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pumpAndSettle();
    expect(find.byType(ProOffer), findsOneWidget);
    expect(find.textContaining('not Found'), findsNothing);
  });
}
