import 'package:urbantutorsapp/utils/email_utils.dart';
class AdminProfileResponseModel {
  final bool success;
  final AdminProfileData? data;
  final String message;

  AdminProfileResponseModel({
    required this.success,
    this.data,
    required this.message,
  });

  factory AdminProfileResponseModel.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? dataMap;
    if (json['data'] is Map) {
      dataMap = Map<String, dynamic>.from(json['data']);
    } else if (json['data'] is List &&
        (json['data'] as List).isNotEmpty &&
        (json['data'] as List).first is Map) {
      dataMap = Map<String, dynamic>.from((json['data'] as List).first);
    } else if (json['user'] is Map) {
      dataMap = Map<String, dynamic>.from(json['user']);
    } else if (json['profile'] is Map) {
      dataMap = Map<String, dynamic>.from(json['profile']);
    } else if (json['tutorburo_id'] != null ||
        json['tutorburo_profile_id'] != null ||
        json['bureau_name'] != null ||
        json['tutorburo_name'] != null) {
      dataMap = json;
    }

    return AdminProfileResponseModel(
      success: json['success'] == true ||
          json['success'] == 1 ||
          json['success'] == 'true' ||
          json['status'] == 200 ||
          json['status'] == true,
      data: dataMap != null ? AdminProfileData.fromJson(dataMap) : null,
      message: json['message']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'data': data?.toJson(),
      'message': message,
    };
  }
}

// class AdminProfileData {
//   final int? tutorburoId;
//   final int? tutorburoProfileId;
//   final String? tutorburoName;
//   final String? tutorburoMobile;
//   final double? totalCoins;
//   final double? totalSpentCoins;
//   final double? totalAvailableCoins;
//   final int? tutorburoProfileStatus;
//   final String? profilePicture;
//   final String? agencyLogo;
//   final String? fullName;
//   final String? phone;
//   final String? email;
//   final String? agencyName;
//   final String? yearInBusiness;
//   final String? fbLink;
//   final String? instaLink;
//   final String? telLink;
//   final String? location;
//   final String? state;
//   final String? accountHolderName;
//   final String?   bankName;
//   final String? accountNumber;
//   final String? ifscCode;
//   final int? placeId;
//   final double? latitude;
//   final double? longitude;
//   final String? createdAt;
//   final String? updatedAt;

//   AdminProfileData({
//     this.tutorburoId,
//     this.tutorburoProfileId,
//     this.tutorburoName,
//     this.tutorburoMobile,
//     this.totalCoins,
//     this.totalSpentCoins,
//     this.totalAvailableCoins,
//     this.tutorburoProfileStatus,
//     this.profilePicture,
//     this.agencyLogo,
//     this.fullName,
//     this.phone,
//     this.email,
//     this.agencyName,
//     this.yearInBusiness,
//     this.fbLink,
//     this.instaLink,
//     this.telLink,
//     this.location,
//     this.state,
//     this.accountHolderName,
//     this.bankName,
//     this.accountNumber,
//     this.ifscCode,
//     this.placeId,
//     this.latitude,
//     this.longitude,
//     this.createdAt,
//     this.updatedAt,
//   });

//   factory AdminProfileData.fromJson(Map<String, dynamic> json) {
//     int? _int(dynamic v) {
//       if (v == null) return null;
//       if (v is int) return v;
//       if (v is String && v.isNotEmpty) return int.tryParse(v);
//       if (v is double) return v.toInt();
//       return null;
//     }

//     double? _double(dynamic v) {
//       if (v == null) return null;
//       if (v is double) return v;
//       if (v is int) return v.toDouble();
//       if (v is String && v.isNotEmpty) return double.tryParse(v);
//       return null;
//     }

//     String? _str(dynamic v) => v == null ? null : v.toString();

//     return AdminProfileData(
//       tutorburoId: _int(json['tutorburo_id'] ?? json['id']),
//       tutorburoProfileId: _int(json['tutorburo_profile_id'] ?? json['profile_id']),
//       tutorburoName: _str(json['tutorburo_name'] ?? json['name']),
//       tutorburoMobile:
//           _str(json['tutorburo_mobile'] ?? json['mobile'] ?? json['tutorbureau_number']),
//       totalCoins: _double(json['total_coins']),
//       totalSpentCoins: _double(json['total_spent_coins']),
//       totalAvailableCoins: _double(json['total_Available_coins'] ?? json['total_available_coins']),
//       tutorburoProfileStatus:
//           _int(json['tutorburo_profile_status'] ?? json['profile_status']),
//       profilePicture: _str(json['profile_picture']),
//       agencyLogo: _str(json['agency_logo']),
//       fullName: _str(json['full_name']),
//       phone: _str(json['phone']),
//       email: _str(json['email']),
//       agencyName: _str(json['agency_name']),
//       yearInBusiness: _str(json['year_in_bussiness'] ?? json['year_in_business']),
//       fbLink: _str(json['fb_link']),
//       instaLink: _str(json['insta_link']),
//       telLink: _str(json['tel_link']),
//       location: _str(json['location']),
//       state: _str(json['state']),
//       accountHolderName: _str(json['account_holder_name']),
//       bankName: _str(json['bank_name']),
//       accountNumber: _str(json['account_number']),
//       ifscCode: _str(json['ifsc_code']),
//       placeId: _int(json['place_id']),
//       latitude: _double(json['latitude']),
//       longitude: _double(json['longitude']),
//       createdAt: _str(json['created_at']),
//       updatedAt: _str(json['updated_at']),
//     );
//   }

//   Map<String, dynamic> toJson() {
//     return {
//       'tutorburo_id': tutorburoId,
//       'tutorburo_profile_id': tutorburoProfileId,
//       'tutorburo_name': tutorburoName,
//       'tutorburo_mobile': tutorburoMobile,
//       'total_coins': totalCoins,
//       'total_spent_coins': totalSpentCoins,
//       'total_Available_coins': totalAvailableCoins,
//       'tutorburo_profile_status': tutorburoProfileStatus,
//       'profile_picture': profilePicture,
//       'agency_logo': agencyLogo,
//       'full_name': fullName,
//       'phone': phone,
//       'email': email,
//       'agency_name': agencyName,
//       'year_in_bussiness': yearInBusiness,
//       'fb_link': fbLink,
//       'insta_link': instaLink,
//       'tel_link': telLink,
//       'location': location,
//       'state': state,
//       'account_holder_name': accountHolderName,
//       'bank_name': bankName,
//       'account_number': accountNumber,
//       'ifsc_code': ifscCode,
//       'place_id': placeId,
//       'latitude': latitude,
//       'longitude': longitude,
//       'created_at': createdAt,
//       'updated_at': updatedAt,
//     };
//   }
// }


class AdminProfileData {
  final int? tutorburoId;
  final int? tutorburoProfileId;
  final String? tutorburoName;
  final String? tutorburoMobile;
  final String? totalCoins;
  final String? totalSpentCoins;
  final String? totalAvailableCoins;
  final int? tutorburoProfileStatus;
  final String? profilePicture;
  final String? agencyLogo;
  final String? fullName;
  final String? phone;
  final String? email;
  final String? agencyName;
  final String? yearInBussiness;
  final String? fbLink;
  final String? instaLink;
  final String? telLink;
  final String? location;
  final String? state;
  final String? accountHolderName;
  final String? bankName;
  final String? accountNumber;
  final String? ifscCode;
  final String? placeId;
  final String? latitude;
  final String? longitude;
  final String? pincode;

  AdminProfileData({
    this.tutorburoId,
    this.tutorburoProfileId,
    this.tutorburoName,
    this.tutorburoMobile,
    this.totalCoins,
    this.totalSpentCoins,
    this.totalAvailableCoins,
    this.tutorburoProfileStatus,
    this.profilePicture,
    this.agencyLogo,
    this.fullName,
    this.phone,
    this.email,
    this.agencyName,
    this.yearInBussiness,
    this.fbLink,
    this.instaLink,
    this.telLink,
    this.location,
    this.state,
    this.accountHolderName,
    this.bankName,
    this.accountNumber,
    this.ifscCode,
    this.placeId,
    this.latitude,
    this.longitude,
    this.pincode,
  });

  factory AdminProfileData.fromJson(Map<String, dynamic> json) {
    final userMap = (json['user'] is Map)
        ? json['user'] as Map
        : (json['userData'] is Map ? json['userData'] as Map : null);

    final phone = [
      json['phone'],
      json['mobile'],
      json['tutorburo_mobile'],
      json['profile_verify_phone'],
      userMap?['mobile'],
      userMap?['phone'],
      // New accounts have their mobile number in the email column.
      for (final v in [json['email'], userMap?['email']])
        if (RegExp(r'^\d{10}$').hasMatch('$v'.trim())) v,
    ].map((v) => (v ?? '').toString().trim()).firstWhere(
        (v) => v.isNotEmpty && v.toLowerCase() != 'null',
        orElse: () => '');

    return AdminProfileData(
      tutorburoId: json['tutorburo_id'] is int
          ? json['tutorburo_id'] as int
          : int.tryParse('${json['tutorburo_id'] ?? json['id'] ?? json['user_id'] ?? ''}'),
      tutorburoProfileId: json['tutorburo_profile_id'] is int
          ? json['tutorburo_profile_id'] as int
          : int.tryParse('${json['tutorburo_profile_id'] ?? json['profile_id'] ?? ''}'),
      tutorburoName: (json['tutorburo_name'] ??
              json['name'] ??
              json['bureau_name'] ??
              json['agency_name'] ??
              json['full_name'] ??
              userMap?['name'] ??
              userMap?['full_name'])
          ?.toString(),
      tutorburoMobile: (json['tutorburo_mobile'] ??
              json['mobile'] ??
              json['phone'] ??
              json['tutorbureau_number'] ??
              userMap?['mobile'] ??
              userMap?['phone'])
          ?.toString(),
      totalCoins: json['total_coins']?.toString(),
      totalSpentCoins: json['total_spent_coins']?.toString(),
      totalAvailableCoins: (json['total_Available_coins'] ?? json['total_available_coins'])?.toString(),
      tutorburoProfileStatus: (json['tutorburo_profile_status'] != null)
          ? (json['tutorburo_profile_status'] is int
              ? json['tutorburo_profile_status'] as int
              : int.tryParse('${json['tutorburo_profile_status']}'))
          : (json['profile_status'] is int
              ? json['profile_status'] as int
              : int.tryParse('${json['profile_status'] ?? ''}')),
      profilePicture: (json['profile_picture'] ??
              json['profile_image'] ??
              json['image'] ??
              json['photo'] ??
              json['avatar'] ??
              json['picture'] ??
              userMap?['profile_picture'] ??
              userMap?['profile_image'] ??
              userMap?['avatar'])
          ?.toString(),
      agencyLogo: (json['agency_logo'] ??
              json['logo'] ??
              json['agencyLogo'] ??
              json['bureau_logo'] ??
              json['tutorburo_logo'] ??
              json['tutor_bureau_logo'] ??
              json['agency_image'] ??
              json['agency_picture'] ??
              userMap?['agency_logo'] ??
              userMap?['logo'])
          ?.toString(),
      fullName: (json['full_name'] ??
              json['name'] ??
              json['fullName'] ??
              json['tutorburo_name'] ??
              userMap?['name'] ??
              userMap?['full_name'])
          ?.toString(),
      phone: phone.isEmpty ? null : phone,
      email: firstValidEmail([
        json['email'],
        json['tutor_bureau_email'],
        json['tutorburo_email'],
        json['bureau_email'],
        json['user_email'],
        userMap?['email'],
        userMap?['user_email'],
      ]),
      agencyName: (json['agency_name'] ??
              json['agencyName'] ??
              json['tutorburo_name'] ??
              json['bureau_name'])
          ?.toString(),
      yearInBussiness: (json['year_in_bussiness'] ??
              json['year_in_business'] ??
              json['years_in_business'] ??
              json['years_in_bussiness'] ??
              json['experience'] ??
              json['year_business'])
          ?.toString(),
      fbLink: (json['fb_link'] ?? json['facebook'] ?? json['facebook_link'])?.toString(),
      instaLink: (json['insta_link'] ?? json['instagram'] ?? json['instagram_link'])?.toString(),
      telLink: (json['tel_link'] ?? json['telegram'] ?? json['whatsapp'] ?? json['wh_link'])?.toString(),
      location: (json['location'] ?? json['address'] ?? json['city'])?.toString(),
      state: json['state']?.toString(),
      accountHolderName: json['account_holder_name']?.toString(),
      bankName: json['bank_name']?.toString(),
      accountNumber: (json['account_number'] ?? json['account_no'])?.toString(),
      ifscCode: (json['ifsc_code'] ?? json['ifsc'])?.toString(),
      placeId: json['place_id']?.toString(),
      latitude: json['latitude']?.toString(),
      longitude: json['longitude']?.toString(),
      pincode: (json['pincode'] ?? json['pin_code'] ?? json['zipcode'] ?? json['zip_code'])?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'tutorburo_id': tutorburoId,
      'tutorburo_profile_id': tutorburoProfileId,
      'tutorburo_name': tutorburoName,
      'tutorburo_mobile': tutorburoMobile,
      'total_coins': totalCoins,
      'total_spent_coins': totalSpentCoins,
      'total_Available_coins': totalAvailableCoins,
      'tutorburo_profile_status': tutorburoProfileStatus,
      'profile_picture': profilePicture,
      'agency_logo': agencyLogo,
      'full_name': fullName,
      'phone': phone,
      'email': email,
      'agency_name': agencyName,
      'year_in_bussiness': yearInBussiness,
      'fb_link': fbLink,
      'insta_link': instaLink,
      'tel_link': telLink,
      'location': location,
      'state': state,
      'account_holder_name': accountHolderName,
      'bank_name': bankName,
      'account_number': accountNumber,
      'ifsc_code': ifscCode,
      'place_id': placeId,
      'latitude': latitude,
      'longitude': longitude,
      'pincode': pincode,
    };
  }

  AdminProfileData copyWith({
    int? tutorburoId,
    int? tutorburoProfileId,
    String? tutorburoName,
    String? tutorburoMobile,
    String? totalCoins,
    String? totalSpentCoins,
    String? totalAvailableCoins,
    int? tutorburoProfileStatus,
    String? profilePicture,
    String? agencyLogo,
    String? fullName,
    String? phone,
    String? email,
    String? agencyName,
    String? yearInBussiness,
    String? fbLink,
    String? instaLink,
    String? telLink,
    String? location,
    String? state,
    String? accountHolderName,
    String? bankName,
    String? accountNumber,
    String? ifscCode,
    String? placeId,
    String? latitude,
    String? longitude,
    String? pincode,
  }) {
    return AdminProfileData(
      tutorburoId: tutorburoId ?? this.tutorburoId,
      tutorburoProfileId: tutorburoProfileId ?? this.tutorburoProfileId,
      tutorburoName: tutorburoName ?? this.tutorburoName,
      tutorburoMobile: tutorburoMobile ?? this.tutorburoMobile,
      totalCoins: totalCoins ?? this.totalCoins,
      totalSpentCoins: totalSpentCoins ?? this.totalSpentCoins,
      totalAvailableCoins: totalAvailableCoins ?? this.totalAvailableCoins,
      tutorburoProfileStatus: tutorburoProfileStatus ?? this.tutorburoProfileStatus,
      profilePicture: profilePicture ?? this.profilePicture,
      agencyLogo: agencyLogo ?? this.agencyLogo,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      agencyName: agencyName ?? this.agencyName,
      yearInBussiness: yearInBussiness ?? this.yearInBussiness,
      fbLink: fbLink ?? this.fbLink,
      instaLink: instaLink ?? this.instaLink,
      telLink: telLink ?? this.telLink,
      location: location ?? this.location,
      state: state ?? this.state,
      accountHolderName: accountHolderName ?? this.accountHolderName,
      bankName: bankName ?? this.bankName,
      accountNumber: accountNumber ?? this.accountNumber,
      ifscCode: ifscCode ?? this.ifscCode,
      placeId: placeId ?? this.placeId,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      pincode: pincode ?? this.pincode,
    );
  }
}
