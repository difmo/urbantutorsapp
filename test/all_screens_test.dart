import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:urbantutorsapp/models/grabbed_lead_model.dart';
import 'package:urbantutorsapp/models/lead__model.dart';
import 'package:urbantutorsapp/models/tutor_lead.dart';
import 'package:urbantutorsapp/screens/admin/add_tutor_admin.dart';
import 'package:urbantutorsapp/screens/admin/admin_dashboard.dart';
import 'package:urbantutorsapp/screens/admin/admin_pending_screen.dart';
import 'package:urbantutorsapp/screens/admin/admin_profile_form.dart';
import 'package:urbantutorsapp/screens/admin/admin_profile_screen.dart';
import 'package:urbantutorsapp/screens/admin/admin_support_screen.dart';
import 'package:urbantutorsapp/screens/admin/create_lead_screen.dart';
import 'package:urbantutorsapp/screens/admin/feedback_admin.dart';
import 'package:urbantutorsapp/screens/admin/history_admin.dart';
import 'package:urbantutorsapp/screens/admin/lead_details_screen.dart';
import 'package:urbantutorsapp/screens/admin/notification_admin.dart';
import 'package:urbantutorsapp/screens/admin/promot_admin.dart';
import 'package:urbantutorsapp/screens/admin/transaction_admin.dart';
import 'package:urbantutorsapp/screens/auth/login_screen.dart';
import 'package:urbantutorsapp/screens/auth/otp_screen.dart';
import 'package:urbantutorsapp/screens/auth/register_screen.dart';
import 'package:urbantutorsapp/screens/auth/role_intro_screen.dart';
import 'package:urbantutorsapp/screens/student/chapter_details_screen.dart';
import 'package:urbantutorsapp/screens/student/childs_screens/coins_student.dart';
import 'package:urbantutorsapp/screens/student/childs_screens/feedback_student.dart';
import 'package:urbantutorsapp/screens/student/childs_screens/history_student.dart';
import 'package:urbantutorsapp/screens/student/childs_screens/notification_student.dart';
import 'package:urbantutorsapp/screens/student/childs_screens/student_profile_screen.dart';
import 'package:urbantutorsapp/screens/student/childs_screens/support_student.dart';
import 'package:urbantutorsapp/screens/student/childs_screens/transactions_student.dart';
import 'package:urbantutorsapp/screens/student/childs_screens/upgrade_screen.dart';
import 'package:urbantutorsapp/screens/student/mycourses_student.dart';
import 'package:urbantutorsapp/screens/student/notes_screen.dart';
import 'package:urbantutorsapp/screens/student/pdf_courses_screen.dart';
import 'package:urbantutorsapp/screens/student/search_tutor_screen.dart';
import 'package:urbantutorsapp/screens/student/student_dashboard.dart';
import 'package:urbantutorsapp/screens/student/student_profile_form.dart';
import 'package:urbantutorsapp/screens/tutor/enquiry_details_page_tutor.dart';
import 'package:urbantutorsapp/screens/tutor/feedback_tutor.dart';
import 'package:urbantutorsapp/screens/tutor/get_pro_membership.dart';
import 'package:urbantutorsapp/screens/tutor/grabbed_lead_details_page.dart';
import 'package:urbantutorsapp/screens/tutor/mycourses_tutor.dart';
import 'package:urbantutorsapp/screens/tutor/notes_tutor.dart';
import 'package:urbantutorsapp/screens/tutor/notification_tutor.dart';
import 'package:urbantutorsapp/screens/tutor/review_tutor.dart';
import 'package:urbantutorsapp/screens/tutor/student_peding_screen.dart';
import 'package:urbantutorsapp/screens/tutor/support_tutor.dart';
import 'package:urbantutorsapp/screens/tutor/teacher_pending_screen.dart';
import 'package:urbantutorsapp/screens/tutor/transactions_tutor.dart';
import 'package:urbantutorsapp/screens/tutor/tutor_chat_screen.dart';
import 'package:urbantutorsapp/screens/tutor/tutor_coins_screen.dart';
import 'package:urbantutorsapp/screens/tutor/tutor_courses_screen.dart';
import 'package:urbantutorsapp/screens/tutor/tutor_dashboard.dart';
import 'package:urbantutorsapp/screens/tutor/tutor_profile.dart';
import 'package:urbantutorsapp/screens/tutor/tutor_profile_form.dart';
import 'package:urbantutorsapp/screens/tutor/tutor_pyq_screen.dart';
import 'package:urbantutorsapp/screens/welcome/welcome_screen.dart';
import 'package:urbantutorsapp/services/api_service.dart';
import 'package:urbantutorsapp/theme/app_theme.dart';
import 'package:urbantutorsapp/utils/session.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';
import 'package:urbantutorsapp/widgets/admin_drawer.dart';
import 'package:urbantutorsapp/widgets/student_drawer.dart';
import 'package:urbantutorsapp/widgets/tutor_drawer.dart';

const _longName = 'Venkatanarasimharajuvaripeta Subramaniam Krishnamurthy';
const _longPlace = 'Flat 402, Shree Sai Residency, Gomti Nagar Extension, '
    'Lucknow, Uttar Pradesh 226010';

const _lead = {
  'id': 11,
  'user_id': 7,
  'student_name': _longName,
  'student_id': 'S0000025',
  'board_name': 'CBSE',
  'course_name': '10th',
  'subject_name': 'Social Science',
  'coins': '150',
  'lead_count': 3,
  'lead_status': '1',
  'lead_message': 'Active',
  'remark': 'Needs evening classes four days a week, preferably a tutor with '
      'more than five years of experience.',
  'share_status': 1,
  'mobile': '9000000000',
  'price': '1500.00',
  'state': 'Uttar Pradesh',
  'location': _longPlace,
  'mode': 'Offline',
  'status': 1,
  'created_at': '2026-12-01T10:00:00.000000Z',
};

const _grabbed = {
  'grab_lead_id': 5,
  'lead_id': 11,
  'fake_lead_status': 0,
  'lead_wonner_name': _longName,
  'lead_wonner_number': '9000000001',
  'student_id': 'S0000025',
  'student_name': _longName,
  'student_mobile': '9000000000',
  'board_name': 'CBSE',
  'course_name': '10th',
  'subjectname': 'Social Science',
  'price': '1500.00',
  'location': _longPlace,
  'state': 'Uttar Pradesh',
  'coins': '150',
  'mode': 'Offline',
  'remark': 'Evening classes',
  'teacher_name': _longName,
};

const _profile = {
  'id': 7,
  'tutorburo_id': 7,
  'tutorburo_name': _longName,
  'name': _longName,
  'full_name': _longName,
  'student_name': _longName,
  'teacher_name': _longName,
  'agency_name': 'Sri Venkateswara Coaching and Tuition Bureau',
  'email': 'a.very.long.email.address@example-institute.co.in',
  'mobile': '9000000000',
  'location': _longPlace,
  'state': 'Uttar Pradesh',
  'pincode': '226010',
  'latitude': 26.85,
  'longitude': 80.95,
  'board_name': 'CBSE',
  'course_name': '10th',
  'subject_name': 'Maths',
  'price': '500',
  'total_coins': 123456,
  'total_Available_coins': 98765,
  'total_spent_coins': 24691,
  'rating': 4,
  'experience_years': 5,
  'min_amount': 300,
  'max_amount': 500,
  'qualification': 'M.Sc Mathematics, B.Ed',
  'mode': 'Both',
  'teaching_details': [
    {'board_id': 8, 'class_id': 92, 'subject_id': 550},
  ],
};

/// Realistic replies by path; [empty] answers like a brand-new account.
class _Api implements HttpClientAdapter {
  _Api({required this.status, this.empty = false});
  final int status;
  final bool empty;

  dynamic _data(String path) {
    if (path.contains('master_data')) {
      return {
        'board_Lead': [
          {'board_Id': 8, 'board_lable': 'CBSE'},
          {'board_Id': 9, 'board_lable': 'State Board of Uttar Pradesh'},
        ],
        'board_NotePyq': [
          {'board_Id': 1, 'board_lable': 'CBSE'},
        ],
        'teachers_list': [
          {'teacher_id': 296, 'name': _longName, 'mobile': 'xxxxxx9777'}
        ],
        'student_list': [
          {'student_id': 295, 'name': _longName, 'mobile': 'xxxxxx1949'}
        ],
        'tutor_beuro_list': [
          {'tutor_beuro_id': 299, 'name': _longName, 'mobile': 'xxxxxx6859'}
        ],
        'teacher_pro_subscription': [
          {
            'id': 1,
            'subscription_type': 'Top View',
            'duration': 1,
            'price': '3000.00',
            'description': 'Shown at the top of search results',
            'status': 1,
            'created_at': '2025-03-01T17:34:28.000000Z'
          }
        ],
      };
    }
    if (path.contains('user_profile')) {
      return {
        ..._profile,
        'profile_status': status,
        'tutorburo_profile_status': status,
      };
    }
    if (empty) return path.contains('my_coins') ? {} : [];
    if (path.contains('grablead_veiw')) return [_grabbed, _grabbed];
    if (path.contains('leads') || path.contains('decllin')) {
      return [_lead, _lead, _lead];
    }
    if (path.contains('get_coins')) {
      return [
        for (var i = 1; i < 5; i++)
          {
            'id': i,
            'coins': 1000 * i,
            'amount': '${999 * i}.00',
            'DiscountAmount': '100.00',
            'DiscountPercentage': 10,
            'offers': 1,
            'description': 'Best value pack for active tutors',
            'status': 1,
          }
      ];
    }
    if (path.contains('my_coins')) {
      return {
        'total_Available_balance': 98765,
        'total_spent_balance': 24691,
        'total_balance': 123456,
        'coinsDetails': [
          {
            'id': 1,
            'user_id': 7,
            'order_id': 'order_ABCDEFGHIJKLMNOP',
            'transaction_status': 1,
            'receipt_id': 'rcpt_1234567890123',
            'amount': '999.00',
            'coins': 1000,
            'created_at': '2026-12-01T10:00:00.000000Z'
          }
        ],
      };
    }
    if (path.contains('transaction_view')) {
      return [
        {
          'id': 1,
          'user_id': 7,
          'cr_balance': '1000.00',
          'dr_balance': '0',
          'reason': 'Coins purchased from the wallet using online payment',
          'created_at': '2026-12-01 10:00:00'
        },
        {
          'id': 2,
          'user_id': 7,
          'cr_balance': '0',
          'dr_balance': '150',
          'grablead_id': 5,
          'reason': 'Lead grabbed',
          'created_at': '2026-12-02 10:00:00'
        },
      ];
    }
    if (path.contains('course')) {
      return [
        {
          'id': 1,
          'course_name': 'Complete Physics Revision Notes for Class 12 Boards',
          'description': 'Chapter-wise notes with solved examples. ' * 4,
          'coins': 250,
          'rating': 4.5,
          'pdf': 'sample.pdf',
          'number': 120,
          'status': 1,
        }
      ];
    }
    if (path.contains('pro_membership_view')) {
      return {
        'status': 1,
        'subscription_type': 'Top View',
        'start_date': '2026-12-01',
        'end_date': '2027-12-01',
        'price': '3000.00',
      };
    }
    if (path.toLowerCase().contains('nearby')) {
      return [
        {
          'id': 1,
          'name': _longName,
          'mobile': '9000000000',
          'subject': 'Social Science',
          'distance': 3.4567,
          'latitude': 26.8,
          'longitude': 80.9
        }
      ];
    }
    return [];
  }

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    final path = options.path;
    final body = path.contains('notifications')
        ? {
            'success': true,
            'user_id': 7,
            'notification_count': empty ? 0 : 2,
            'notifications': [
              if (!empty)
                for (var i = 0; i < 3; i++)
                  {
                    'id': i + 1,
                    'message': 'New lead near $_longPlace for Maths 10th. ' * 2,
                    'is_read': i == 0 ? 1 : 0,
                    'status': 1,
                    'message_created_at': '2026-12-01 10:00:00',
                  }
            ],
          }
        : {'success': true, 'message': 'ok', 'data': _data(path)};
    return ResponseBody.fromString(jsonEncode(body), 200, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType]
    });
  }

  @override
  void close({bool force = false}) {}
}

final _http = MockClient((req) async {
  final path = req.url.path.toLowerCase();
  dynamic data = [];
  if (path.contains('chapter') && path.contains('detail')) {
    data = {
      'chapter_id': 1,
      'ChapterName': 'Quadratic Equations and Their Real-World Applications',
      'subjectname': 'Maths',
      'chapter_detail': [
        {
          'id': 1,
          'heding_name': 'What is a quadratic equation?',
          'image': 'figure.png',
          'content': 'An equation of the form ax² + bx + c = 0. ' * 6,
        }
      ],
    };
  } else if (path.contains('chapter')) {
    data = [
      {'chapter_id': 1, 'ChapterName': 'Quadratic Equations'}
    ];
  } else if (path.contains('subject')) {
    data = [
      {'subject_id': 550, 'subjectname': 'Social Science', 'class_id': 92}
    ];
  } else if (path.contains('class')) {
    data = [
      {'class_id': 92, 'ClassName': '10th', 'board_id': 8}
    ];
  }
  return http.Response(jsonEncode({'success': true, 'data': data}), 200);
});

class _Case {
  const _Case(this.name, this.build,
      {this.role = 2, this.status = 2, this.loggedIn = true});
  final String name;
  final Widget Function() build;
  final int role;
  final int status;
  final bool loggedIn;
}

Widget _drawer(Widget d) => Scaffold(body: Align(child: d));

final _cases = <_Case>[
  _Case('welcome', () => const WelcomeScreen(), loggedIn: false),
  _Case('role intro', () => const RoleIntroScreen(role: 'tutor', roleId: 2),
      loggedIn: false),
  _Case('login', () => const LoginScreen(role: 'tutor', roleId: 2),
      loggedIn: false),
  _Case('register', () => const RegisterScreen(role: 'tutor', roleId: 2),
      loggedIn: false),
  _Case(
      'otp',
      () => const OTPScreen(
          phone: '9000000000', role: 'tutor', roleId: 2, otp: '', name: ''),
      loggedIn: false),
  // Tutor
  _Case('tutor dashboard', () => const TutorDashboard()),
  _Case('tutor pending', () => const TeacherPendingScreen(), status: 1),
  _Case('tutor form', () => const TutorProfileFormScreen(), status: 0),
  _Case('tutor profile', () => const TutorProfile()),
  _Case('tutor coins', () => const TutorCoinsScreen()),
  _Case('tutor courses', () => const TutorCoursesScreen()),
  _Case('tutor my courses', () => const MycoursesTutor()),
  _Case('tutor notes', () => const NotesTutor()),
  _Case('tutor pyq', () => const TutorPyqScreen()),
  _Case('tutor chat',
      () => const TutorChatScreen(latitude: 26.8, longitude: 80.9)),
  _Case('tutor transactions', () => const TransactionsTutor()),
  _Case('tutor notifications', () => const NotificationTutor()),
  _Case('tutor feedback', () => const FeedbackTutor()),
  _Case('tutor review', () => const ReviewTutor()),
  _Case('tutor support', () => const SupportTutor()),
  _Case('tutor membership', () => const GetProMembership()),
  _Case('tutor lead details',
      () => LeadDetailPage(enquiry: TutorLead.fromJson({..._lead}))),
  _Case('tutor grabbed lead',
      () => GrabbedLeadDetailsPage(enquiry: GrabLead.fromJson({..._grabbed}))),
  _Case('tutor drawer', () => _drawer(Tutordrawer())),
  // Student
  _Case('student dashboard', () => const StudentDashboardScreen(), role: 3),
  _Case('student pending', () => const StudentPendingScreen(),
      role: 3, status: 1),
  _Case('student form', () => const StudentProfileFormScreen(),
      role: 3, status: 0),
  _Case('student profile', () => const StudentProfileScreen(), role: 3),
  _Case('student search tutor', () => const SearchTutorScreen(), role: 3),
  _Case('student notes', () => const NotesScreen(), role: 3),
  _Case('student chapter', () => const ChapterDetailsScreen(chapterId: 1),
      role: 3),
  _Case('student pdf courses', () => const PDFCoursesScreen(), role: 3),
  _Case('student my courses', () => const MycoursesStudent(), role: 3),
  _Case('student coins', () => const CoinsStudentScreen(), role: 3),
  _Case('student upgrade', () => const Upgradescreen(), role: 3),
  _Case('student transactions', () => const TransactionsStudent(), role: 3),
  _Case('student notifications', () => const NotificationStudent(), role: 3),
  _Case('student history', () => const HistoryStudent(), role: 3),
  _Case('student feedback', () => const FeedbackStudent(), role: 3),
  _Case('student support', () => const SupportStudent(), role: 3),
  _Case('student drawer', () => _drawer(StudentDrawer()), role: 3),
  // Bureau
  _Case('bureau dashboard', () => const AdminDashboard(), role: 5),
  _Case('bureau pending', () => const AdminPendingScreen(), role: 5, status: 1),
  _Case('bureau form', () => const AdminProfileForm(), role: 5, status: 0),
  _Case('bureau profile', () => const AdminProfileScreen(), role: 5),
  _Case('bureau create lead', () => const CreateLeadScreen(), role: 5),
  _Case('bureau lead details',
      () => LeadDetailsScreen(enquiry: StudentLead.fromJson({..._lead})),
      role: 5),
  _Case('bureau add tutor', () => const AddTutorAdmin(), role: 5),
  _Case('bureau promote', () => const PromotAdmin(), role: 5),
  _Case('bureau history', () => const HistoryAdmin(), role: 5),
  _Case('bureau transactions', () => const TransactionAdmin(), role: 5),
  _Case('bureau notifications', () => const NotificationAdmin(), role: 5),
  _Case('bureau feedback', () => const FeedbackAdmin(), role: 5),
  _Case('bureau support', () => const AdminSupportScreen(), role: 5),
  _Case('bureau drawer', () => _drawer(Admindrawer()), role: 5),
];

/// Opens every screen of the app on a small phone, with enlarged text and long
/// content, and with a new account's empty data. Fails on any crash or layout
/// overflow.
void main() {
  Future<void> run(WidgetTester tester, _Case c,
      {required bool empty, required double textScale}) async {
    final errors = <String>[];
    final old = FlutterError.onError;
    FlutterError.onError = (d) {
      final s = d.toString();
      // Network images can't load in tests.
      if (s.contains('NetworkImageLoadException')) return;
      final at =
          RegExp(r'(?:lib|screens|widgets|controllers|models)/[\w/]+\.dart:\d+')
              .allMatches(s)
              .map((m) => m[0])
              .take(3)
              .join(' ');
      errors.add('${d.exceptionAsString().split('\n').first} @ $at');
    };

    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('razorpay_flutter'), (call) async => null);
    StorageService.resetCache();
    SharedPreferences.setMockInitialValues(c.loggedIn
        ? {
            'auth_token': 'tok',
            'role_id': c.role,
            'user_id': '7',
          }
        : <String, Object>{});
    Get.testMode = true;
    ApiService.dio.httpClientAdapter = _Api(status: c.status, empty: empty);

    await http.runWithClient(() async {
      if (c.loggedIn) {
        await StorageService.saveUserSession(
            token: 'tok',
            roleId: c.role,
            profileStatus: c.status,
            userId: 7,
            userName: _longName,
            userPhone: '9000000000');
      }
      Session.registerControllers();
      await tester.pumpWidget(
          GetMaterialApp(theme: AppTheme.lightTheme, home: c.build()));
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      // Scroll through, so content below the fold is laid out as well.
      final lists = find.byType(Scrollable);
      for (var i = 0; i < 6 && lists.evaluate().isNotEmpty; i++) {
        final vertical = lists.evaluate().where((e) =>
            (e.widget as Scrollable).axisDirection == AxisDirection.down);
        if (vertical.isEmpty) break;
        await tester.drag(
            find.byWidget(vertical.first.widget), const Offset(0, -400),
            warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 300));
      }
    }, () => _http);

    final thrown = tester.takeException();
    if (thrown != null) errors.add('$thrown'.split('\n').first);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 12));
    tester.takeException();
    Get.reset();
    FlutterError.onError = old;
    for (final e in errors.toSet()) {
      debugPrint('SWEEP ${c.name} [$empty $textScale] $e');
    }
    expect(errors.toSet(), isEmpty);
  }

  for (final c in _cases) {
    testWidgets('${c.name}: small phone', (t) async {
      await run(t, c, empty: false, textScale: 1);
    });
    testWidgets('${c.name}: large text', (t) async {
      await run(t, c, empty: false, textScale: 1.3);
    });
    testWidgets('${c.name}: new account', (t) async {
      await run(t, c, empty: true, textScale: 1);
    });
  }
}
