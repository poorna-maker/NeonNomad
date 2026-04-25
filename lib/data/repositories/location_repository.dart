import 'package:flutter_swift/services/location_service.dart';
import 'package:flutter_swift/services/storage_service.dart';

class LocationRepository {
  Future<String> getLocation() async {
    final location = await LocationService.getLocationByString();
    await StorageService.saveLocation(location);
    return location;
  }

  Future<String> getCachedLocation() async {
    return await StorageService.getSavedLocation();
  }
}
