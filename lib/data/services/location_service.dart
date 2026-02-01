import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

import '../../core/services/log_service.dart';
import '../../core/constants/app_constants.dart';

class LocationService {
  LocationService._privateConstructor();
  static final LocationService instance = LocationService._privateConstructor();

  bool _isInitialized = false;
  bool _serviceEnabled = false;
  LocationPermission? _permission;
  Position? _currentPosition;
  StreamSubscription<Position>? _positionSubscription;

  bool get isInitialized => _isInitialized;
  bool get serviceEnabled => _serviceEnabled;
  Position? get currentPosition => _currentPosition;

  Future<void> init() async {
    if (_isInitialized) return;

    try {
      _serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!_serviceEnabled) {
        LogService.warning('Location services are disabled');
        return;
      }

      _permission = await Geolocator.checkPermission();
      if (_permission == LocationPermission.denied) {
        _permission = await Geolocator.requestPermission();
        if (_permission == LocationPermission.denied) {
          LogService.warning('Location permissions are denied');
          return;
        }
      }

      if (_permission == LocationPermission.deniedForever) {
        LogService.error('Location permissions are permanently denied');
        return;
      }

      _currentPosition = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: AppConstants.locationTimeoutSeconds),
      );

      _isInitialized = true;
      LogService.success('Location service initialized');
    } catch (e, stackTrace) {
      LogService.error('Location service init failed', error: e, stackTrace: stackTrace);
    }
  }

  Future<Position?> getCurrentPosition() async {
    if (!_isInitialized) {
      await init();
    }

    if (!_serviceEnabled) {
      LogService.warning('Location services not enabled');
      return null;
    }

    try {
      _currentPosition = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: AppConstants.locationTimeoutSeconds),
      );

      LogService.debug('Got current position', data: {
        'lat': _currentPosition?.latitude,
        'lng': _currentPosition?.longitude,
      });

      return _currentPosition;
    } catch (e, stackTrace) {
      LogService.error('Get current position failed', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  Future<Position?> getCurrentLocation() async {
    return await getCurrentPosition();
  }

  Future<String?> getAddressFromLatLng(double latitude, double longitude) async {
    try {
      final placemarks = await placemarkFromCoordinates(latitude, longitude);
      if (placemarks.isEmpty) return null;

      final place = placemarks.first;
      final parts = <String>[];
      if (place.street?.isNotEmpty == true) parts.add(place.street!);
      if (place.locality?.isNotEmpty == true) parts.add(place.locality!);
      if (place.administrativeArea?.isNotEmpty == true) parts.add(place.administrativeArea!);
      if (place.country?.isNotEmpty == true) parts.add(place.country!);

      final address = parts.join(', ');
      LogService.debug('Got address: $address');
      return address.isNotEmpty ? address : 'Unknown Location';
    } catch (e, stackTrace) {
      LogService.error('Get address failed', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  Future<double?> getDistanceToLocation({
    required double targetLat,
    required double targetLng,
  }) async {
    final position = await getCurrentPosition();
    if (position == null) return null;

    try {
      return Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        targetLat,
        targetLng,
      );
    } catch (e, stackTrace) {
      LogService.error('Calculate distance failed', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  Future<bool> isNearLocation({
    required double targetLat,
    required double targetLng,
    double radiusMeters = AppConstants.locationRadiusMeters,
  }) async {
    final distance = await getDistanceToLocation(
      targetLat: targetLat,
      targetLng: targetLng,
    );
    if (distance == null) return false;

    final isNear = distance <= radiusMeters;
    LogService.debug('Location check', data: {
      'distance': distance,
      'radius': radiusMeters,
      'isNear': isNear,
    });
    return isNear;
  }

  Stream<Position> getPositionStream() {
    final locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10,
    );
    return Geolocator.getPositionStream(locationSettings: locationSettings);
  }

  void startMonitoring({
    required void Function(Position) onPositionUpdate,
    void Function(Object)? onError,
  }) {
    if (!_isInitialized) {
      LogService.warning('Location service not initialized');
      return;
    }

    _positionSubscription?.cancel();

    _positionSubscription = getPositionStream().listen(
          (position) {
        _currentPosition = position;
        onPositionUpdate(position);
        LogService.debug('Position updated', data: {
          'lat': position.latitude,
          'lng': position.longitude,
        });
      },
      onError: (error) {
        LogService.error('Position stream error', error: error);
        onError?.call(error);
      },
    );

    LogService.success('Started location monitoring');
  }

  void stopMonitoring() {
    _positionSubscription?.cancel();
    _positionSubscription = null;
    LogService.debug('Stopped location monitoring');
  }

  Future<bool> checkPermissions() async {
    try {
      _permission = await Geolocator.checkPermission();
      return _permission == LocationPermission.always ||
          _permission == LocationPermission.whileInUse;
    } catch (e, stackTrace) {
      LogService.error('Check permissions failed', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  Future<bool> requestPermissions() async {
    try {
      _permission = await Geolocator.requestPermission();
      final granted = _permission == LocationPermission.always ||
          _permission == LocationPermission.whileInUse;

      if (granted) {
        LogService.success('Location permissions granted');
      } else {
        LogService.warning('Location permissions denied');
      }
      return granted;
    } catch (e, stackTrace) {
      LogService.error('Request permissions failed', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  Future<void> openLocationSettings() async {
    try {
      await Geolocator.openLocationSettings();
    } catch (e, stackTrace) {
      LogService.error('Open location settings failed', error: e, stackTrace: stackTrace);
    }
  }

  Future<void> openAppSettings() async {
    try {
      await Geolocator.openAppSettings();
    } catch (e, stackTrace) {
      LogService.error('Open app settings failed', error: e, stackTrace: stackTrace);
    }
  }
}
