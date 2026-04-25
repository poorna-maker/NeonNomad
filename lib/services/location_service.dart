import 'dart:io';

import 'package:flutter_swift/core/offline_capitals.dart';
import 'package:flutter_swift/services/storage_service.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

class LocationService {
  static Future<Position> _fetchCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return Future.error("Location Services are not enabled");
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return Future.error("Location permission is denied");
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return Future.error("Location permission is permanently denied");
    }

    return await Geolocator.getCurrentPosition();
  }

  static Future<String> getLocationByString() async {
    try {
      Position position = await _fetchCurrentLocation();

      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      Placemark place = placemarks.first;

      return "${place.locality?.toUpperCase()}, ${place.isoCountryCode}";
    } catch (e) {
      String offlineLocation = await StorageService.getSavedLocation();

      if (offlineLocation == "LOCATION_UNKNOWN") {
        return getEmergencyOfflineCountryCode();
      }
      return offlineLocation;
    }
  }

  static Future<String> getEmergencyOfflineCountryCode() async {
    try {
      final localName = Platform.localeName.toUpperCase();

      String countryCode = localName;
      if (localName.contains("_")) {
        countryCode = localName.split("_").last;
      }

      String city = OfflineData.capitals[countryCode] ?? "OFFLINE";

      return "$city , $countryCode";
    } catch (e) {
      return "WASHINGTON,US";
    }
  }
}
