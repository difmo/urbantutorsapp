import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:urbantutorsapp/models/coin_package.dart';
import 'package:urbantutorsapp/models/lead__model.dart';
import 'package:urbantutorsapp/models/my_coins.dart';
import 'package:urbantutorsapp/models/nearby_student.dart';
import 'package:urbantutorsapp/screens/controllers/location_controller.dart';
import 'package:urbantutorsapp/widgets/locality_field.dart';
import 'package:urbantutorsapp/widgets/support_body.dart';

void main() {
  tearDown(Get.reset);

  testWidgets('suggestions appear after one pause, and picking one fills it in',
      (tester) async {
    var searches = 0;
    final client = MockClient((req) async {
      searches++;
      return http.Response(
          jsonEncode({
            'success': true,
            'data': '<option value="lucknow">lucknow</option>',
          }),
          200);
    });
    final text = TextEditingController(text: 'Delhi');
    addTearDown(text.dispose);

    await http.runWithClient(() async {
      final location = LocationController();
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: LocalityField(
            controller: text,
            location: location,
            format: (s) => s.capitalizeFirst!,
            decoration: (suffix) => InputDecoration(suffixIcon: suffix),
          ),
        ),
      ));
      await tester.pump(const Duration(seconds: 1));
      expect(searches, 0, reason: 'a saved locality needs no search');

      await tester.enterText(find.byType(TextField), 'lu');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(find.byType(TextField), 'luck');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(searches, 1);
      await tester.tap(find.text('Lucknow'));
      await tester.pump(const Duration(seconds: 1));
      expect(text.text, 'Lucknow');
      expect(searches, 1, reason: 'picking a suggestion must not search again');
    }, () => client);
  });

  testWidgets('when the server search fails, the phone lookup is used',
      (tester) async {
    final client = MockClient((_) async => http.Response(
        '{"success":false,"message":"Google API error or no results found"}',
        400));
    final text = TextEditingController();
    addTearDown(text.dispose);

    await http.runWithClient(() async {
      final location = LocationController(
          deviceSearch: (q) async =>
              q == 'Lucknow' ? ['Lucknow, Uttar Pradesh'] : throw 'none');
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: LocalityField(
            controller: text,
            location: location,
            decoration: (suffix) => InputDecoration(suffixIcon: suffix),
          ),
        ),
      ));
      await tester.enterText(find.byType(TextField), 'Lucckknow');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(find.textContaining('type your area yourself'), findsOneWidget);
      expect(text.text, 'Lucckknow', reason: 'typed text is kept');

      await tester.enterText(find.byType(TextField), 'Lucknow');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(find.textContaining('type your area yourself'), findsNothing);
      await tester.tap(find.text('Lucknow, Uttar Pradesh'));
      await tester.pump(const Duration(seconds: 1));
      expect(text.text, 'Lucknow, Uttar Pradesh');
    }, () => client);
  });

  testWidgets('a support query opens an email with the text', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final urls = <String>[];
    // url_launcher's default channel in tests.
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/url_launcher'), (call) async {
      urls.add('${(call.arguments as Map)['url']}');
      return true;
    });
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: SupportBody(faqs: SupportBody.bureau))));

    final send = find.text('Send by email');
    await tester.scrollUntilVisible(send, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(send);
    await tester.pump();
    expect(find.text('Please type your question'), findsOneWidget);
    expect(urls, isEmpty);

    await tester.enterText(find.byType(TextField), 'Coins missing');
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(urls.single, startsWith('mailto:support@urbantutors.pro'));
    expect(urls.single, contains('Coins%20missing'));
  });

  test('odd server values do not break the lists', () {
    final pack = CoinPackage.fromJson(
        {'id': '3', 'coins': '700', 'DiscountPercentage': '10', 'offers': '1'});
    expect([pack.id, pack.coins, pack.discountPercentage], [3, 700, 10]);
    expect(StudentLeadResponse.fromJson({'success': true, 'data': null}).data,
        isEmpty);
    expect(CoinTxn.fromJson({'amount': '999.00'}).finalAmount, 999);
    expect(NearbyStudent.fromJson({'student_name': 'Asha'}).name, 'Asha');
  });
}
