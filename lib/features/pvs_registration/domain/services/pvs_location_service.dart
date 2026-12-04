import 'dart:convert';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:punto_venta_app/core/utils/app_logger.dart';

class PvsGeoPoint {
  const PvsGeoPoint({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;
}

/// GPS actual y geocoding de domicilio para el alta PVS.
///
/// - GPS: `geolocator` (incluye Windows).
/// - Geocode nativo: solo Android/iOS/macOS (`geocoding`).
/// - En Windows/web/desktop: Nominatim HTTP (mismo OSM que el mapa).
class PvsLocationService {
  PvsLocationService({http.Client? httpClient})
      : _http = httpClient ?? http.Client();

  final http.Client _http;

  static bool get isNativeGeocodingSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  Future<PvsGeoPoint> getCurrentCoordinates() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw StateError(
          'Activá el GPS / servicios de ubicación del dispositivo.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        throw StateError('Se necesita permiso de ubicación.');
      }
      if (permission == LocationPermission.deniedForever) {
        throw StateError(
          'Permiso de ubicación denegado. Habilitalo en Ajustes.',
        );
      }

      AppLogger.info('PvsLocation: requesting current position');
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      AppLogger.info(
        'PvsLocation: lat=${position.latitude} lng=${position.longitude}',
      );
      return PvsGeoPoint(
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } on StateError {
      rethrow;
    } catch (e, st) {
      AppLogger.error('PvsLocation: GPS failed', e, st);
      throw StateError(
        'No se pudo obtener la ubicación actual en este dispositivo.',
      );
    }
  }

  /// Resuelve coordenadas a partir del texto de domicilio.
  Future<PvsGeoPoint> geocodeAddress(String address) async {
    final query = address.trim();
    if (query.isEmpty) {
      throw StateError('Ingresá el domicilio para buscar coordenadas.');
    }

    final fullAddress = query.toLowerCase().contains('argentina')
        ? query
        : '$query, Argentina';

    if (isNativeGeocodingSupported) {
      try {
        return await _geocodeNative(fullAddress);
      } catch (e, st) {
        AppLogger.error(
          'PvsLocation: native geocode failed, trying Nominatim',
          e,
          st,
        );
      }
    }

    return _geocodeNominatim(fullAddress);
  }

  Future<PvsGeoPoint> _geocodeNative(String fullAddress) async {
    AppLogger.info('PvsLocation: geocoding native "$fullAddress"');
    final locations = await Geocoding().locationFromAddress(fullAddress);
    if (locations.isEmpty) {
      throw StateError(
        'No se encontraron coordenadas para esa dirección.',
      );
    }
    final first = locations.first;
    AppLogger.info(
      'PvsLocation: geocode lat=${first.latitude} lng=${first.longitude}',
    );
    return PvsGeoPoint(
      latitude: first.latitude,
      longitude: first.longitude,
    );
  }

  Future<PvsGeoPoint> _geocodeNominatim(String fullAddress) async {
    AppLogger.info('PvsLocation: geocoding Nominatim "$fullAddress"');
    final uri = Uri.https(
      'nominatim.openstreetmap.org',
      '/search',
      {
        'q': fullAddress,
        'format': 'json',
        'limit': '1',
      },
    );

    final response = await _http.get(
      uri,
      headers: const {
        'User-Agent': 'punto_venta_app/pvs_registration',
        'Accept': 'application/json',
      },
    );

    if (response.statusCode != 200) {
      throw StateError(
        'No se pudieron buscar coordenadas (servicio no disponible).',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! List || decoded.isEmpty) {
      throw StateError(
        'No se encontraron coordenadas para esa dirección.',
      );
    }

    final first = decoded.first;
    if (first is! Map) {
      throw StateError(
        'No se encontraron coordenadas para esa dirección.',
      );
    }

    final lat = double.tryParse(first['lat']?.toString() ?? '');
    final lon = double.tryParse(first['lon']?.toString() ?? '');
    if (lat == null || lon == null) {
      throw StateError(
        'No se encontraron coordenadas para esa dirección.',
      );
    }

    AppLogger.info('PvsLocation: Nominatim lat=$lat lng=$lon');
    return PvsGeoPoint(latitude: lat, longitude: lon);
  }
}
