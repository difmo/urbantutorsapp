import 'package:urbantutorsapp/utils/api_config.dart';

export 'package:urbantutorsapp/utils/api_config.dart';

class ApiConstants {
  static String get baseUrl => ApiConfig.baseUrl;
  static String get sendOtp => ApiConfig.sendOtp;
  static String get getClassUrl => ApiConfig.getClasses;
  static String get verifyOtp => ApiConfig.verifyOtp;
  static String get getChapterDetails => ApiConfig.getChapterDetails;
  static String get getSubjectUrl => ApiConfig.getSubjects;
  static String get getChapterUrl => ApiConfig.getChapter;
  static String get leadCreateUrl => ApiConfig.fullLeadCreateUrl;
  static String get leadServiceUrl => ApiConfig.leadsView;
  static String get profileService => ApiConfig.userProfile;
  static String get profileUpdate => ApiConfig.profileUpdate;
  static String get userProfileFetch => ApiConfig.userProfile;
  static String get studentProfileUpdate => ApiConfig.studentProfileUpdate;
  static String get masterData => ApiConfig.masterData;

  static String get leadsViewUrl => ApiConfig.fullLeadsViewUrl;
  static String get grabLead => ApiConfig.fullGrabLeadUrl;
  static String get grabLeadView => ApiConfig.fullGrabLeadViewUrl;
  static String get grabLeadDeclineView => ApiConfig.fullGrabLeadDeclineViewUrl;
  static String get grabLeadDecline => ApiConfig.fullGrabLeadDeclineUrl;
}
