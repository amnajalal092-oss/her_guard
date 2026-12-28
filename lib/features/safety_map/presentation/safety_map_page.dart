// NEW SAFETY MAP VERSION
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

class SafetyMapPage extends StatefulWidget {
  const SafetyMapPage({super.key});

  @override
  State<SafetyMapPage> createState() => _SafetyMapPageState();
}

class _SafetyMapPageState extends State<SafetyMapPage> {
  final MapController _mapController = MapController();

  LatLng? currentLocation;
  bool isLoading = false;
  String locationMessage = 'Tap the location button to find your position.';

  static const LatLng defaultLocation = LatLng(33.6844, 73.0479);

  Future<void> getCurrentLocation() async {
    setState(() {
      isLoading = true;
      locationMessage = 'Finding your location...';
    });

    try {
      bool serviceEnabled =
      await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        setState(() {
          locationMessage = 'Please enable your phone location/GPS.';
        });
        return;
      }

      LocationPermission permission =
      await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        setState(() {
          locationMessage = 'Location permission was denied.';
        });
        return;
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          locationMessage =
          'Location permission is permanently denied. Enable it in Settings.';
        });
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      final newLocation = LatLng(
        position.latitude,
        position.longitude,
      );

      if (!mounted) return;

      setState(() {
        currentLocation = newLocation;
        locationMessage = 'Your current location is detected.';
      });

      _mapController.move(newLocation, 16);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        locationMessage = 'Could not get location: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final mapCenter = currentLocation ?? defaultLocation;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Safety Map'),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: mapCenter,
              initialZoom: 13,
            ),
            children: [
              TileLayer(
                urlTemplate:
                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.her_guard',
              ),

              if (currentLocation != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: currentLocation!,
                      width: 55,
                      height: 55,
                      child: const Icon(
                        Icons.location_on,
                        color: Colors.red,
                        size: 45,
                      ),
                    ),
                  ],
                ),
            ],
          ),

          Positioned(
            left: 12,
            right: 12,
            top: 12,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  locationMessage,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),

          Positioned(
            right: 16,
            bottom: 35,
            child: FloatingActionButton(
              onPressed:
              isLoading ? null : getCurrentLocation,
              child: isLoading
                  ? const CircularProgressIndicator()
                  : const Icon(Icons.my_location),
            ),
          ),

          const Positioned(
            left: 8,
            bottom: 8,
            child: Text(
              'Map data © OpenStreetMap contributors',
              style: TextStyle(
                fontSize: 10,
                backgroundColor: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
