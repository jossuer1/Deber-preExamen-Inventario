import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

class LocationService {
  const LocationService();

  Future<Position> getCurrentLocation() async {
    if (!kIsWeb) {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const FormatException('Activa la ubicación del dispositivo.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw const FormatException(
          'Autoriza la ubicación en los ajustes del dispositivo.',
        );
      }
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 12),
      ),
    );
  }

  Uri supplierSearch(String product, String city) => _mapsSearch(
    [
      'proveedores de',
      product.trim(),
      city.trim(),
    ].where((part) => part.isNotEmpty).join(' '),
  );

  Uri positionOnMap(Position position) =>
      coordinatesOnMap(position.latitude, position.longitude);

  Uri coordinatesOnMap(double latitude, double longitude) =>
      _mapsSearch('$latitude,$longitude');

  Uri supplierAddress(String address, String? city) =>
      _mapsSearch([address, ?city].join(', '));

  Uri _mapsSearch(String query) => Uri.https(
    'www.google.com',
    '/maps/search/',
    {'api': '1', 'query': query},
  );

  Future<bool> openMaps(Uri uri) => launchUrl(
    uri,
    mode: LaunchMode.externalApplication,
    webOnlyWindowName: '_blank',
  );
}
