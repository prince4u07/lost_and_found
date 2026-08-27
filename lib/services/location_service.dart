import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

class LocationResult {
  final double latitude;
  final double longitude;
  final String address;

  LocationResult(
      {required this.latitude, required this.longitude, required this.address});
}

class LocationService {
  Future<LocationResult?> getCurrentLocationWithAddress() async {
    final hasPermission = await _ensurePermission();
    if (!hasPermission) return null;

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );

    String address =
        '${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}';
    try {
      final placemarks =
          await placemarkFromCoordinates(position.latitude, position.longitude);
      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
        address = [p.name, p.subLocality, p.locality]
            .where((e) => e != null && e.isNotEmpty)
            .join(', ');
      }
    } catch (_) {
      // Reverse geocoding can fail on some devices/regions - fall back to coordinates.
    }

    return LocationResult(
        latitude: position.latitude,
        longitude: position.longitude,
        address: address);
  }

  double? distanceInKm(double? lat1, double? lon1, double lat2, double lon2) {
    if (lat1 == null || lon1 == null) return null;
    return Geolocator.distanceBetween(lat1, lon1, lat2, lon2) / 1000;
  }

  Future<bool> _ensurePermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return false;

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return false;
    }
    if (permission == LocationPermission.deniedForever) return false;
    return true;
  }
}
