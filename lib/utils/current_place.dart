import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:urbantutorsapp/utils/geo_helper.dart';
import 'package:urbantutorsapp/utils/notify.dart';

typedef CurrentPlace = ({
  String latitude,
  String longitude,
  String pincode,
  String locality,
});

/// Where the phone is now, or null when it can't be found. The user is told
/// why, unless [quiet]: use that when the user didn't ask for the location.
Future<CurrentPlace?> findCurrentPlace({bool quiet = false}) async {
  CurrentPlace? fail(String why) {
    if (!quiet) notify('Error', why);
    return null;
  }

  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return fail('Turn on location on your phone, then try again.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      return fail('Allow location for Urban Tutors in your phone settings.');
    }
    if (permission == LocationPermission.denied) {
      return fail('Location was not allowed.');
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
    final address = await GeoHelper.getAddressFromCoordinates(
        position.latitude, position.longitude);
    if (!quiet) notify('Success', 'Location found');
    return (
      latitude: '${position.latitude}',
      longitude: '${position.longitude}',
      pincode: address?.postalCode ?? '',
      locality: address?.locality ?? '',
    );
  } catch (e) {
    debugPrint('Location failed: $e');
    return fail('Could not find your location. Please try again.');
  }
}
