
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_colors.dart';
import '../data/live_journey_service.dart';

class JourneyPage extends StatefulWidget {
  const JourneyPage({super.key});

  @override
  State<JourneyPage> createState() => _JourneyPageState();
}

class _JourneyPageState extends State<JourneyPage> {
  final MapController _mapController = MapController();

  final startController = TextEditingController();
  final destinationController = TextEditingController();
  final viewerUidController = TextEditingController();

  final LiveJourneyService _liveJourneyService =
  LiveJourneyService();

  LatLng? startLocation;
  LatLng? destinationLocation;
  LatLng? currentLocation;

  List<LatLng> routePoints = [];

  List<PlaceSuggestion> startSuggestions = [];
  List<PlaceSuggestion> destinationSuggestions = [];

  Timer? startDebounce;
  Timer? destinationDebounce;

  StreamSubscription<Position>? locationSubscription;

  bool searchingStart = false;
  bool searchingDestination = false;
  bool calculatingRoute = false;
  bool isTracking = false;

  bool _arrivalPromptShowing = false;
  bool _arrivalPromptDismissed = false;
  bool _isCompletingJourney = false;

  static const double arrivalRadiusMeters = 100;
  static const double arrivalResetRadiusMeters = 150;

  double? distanceKm;
  double? durationMinutes;

  static const LatLng defaultLocation =
  LatLng(33.6844, 73.0479);

  @override
  void dispose() {
    startDebounce?.cancel();
    destinationDebounce?.cancel();

    locationSubscription?.cancel();

    if (isTracking) {
      unawaited(_liveJourneyService.stopSharing());
    }

    startController.dispose();
    destinationController.dispose();
    viewerUidController.dispose();

    super.dispose();
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // SEARCH PLACES USING PHOTON
  void searchPlaces(String query, bool isStart) {
    final timer = isStart ? startDebounce : destinationDebounce;

    timer?.cancel();

    if (query.trim().length < 3) {
      setState(() {
        if (isStart) {
          startSuggestions = [];
          searchingStart = false;
        } else {
          destinationSuggestions = [];
          searchingDestination = false;
        }
      });
      return;
    }

    setState(() {
      if (isStart) {
        searchingStart = true;
      } else {
        searchingDestination = true;
      }
    });

    final newTimer = Timer(
      const Duration(milliseconds: 800),
          () => fetchPlaces(query.trim(), isStart),
    );

    if (isStart) {
      startDebounce = newTimer;
    } else {
      destinationDebounce = newTimer;
    }
  }

  Future<void> fetchPlaces(String query, bool isStart) async {
    try {
      final uri = Uri.https(
        'photon.komoot.io',
        '/api',
        {
          'q': query,
          'limit': '5',
          'lang': 'en',
        },
      );

      final response = await http.get(
        uri,
        headers: {
          'User-Agent': 'HerGuard/1.0',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode != 200) {
        throw Exception('Search service unavailable.');
      }

      final data = jsonDecode(response.body);
      final features = data['features'] as List;

      final results = features
          .map((item) => PlaceSuggestion.fromJson(item))
          .toList();

      if (!mounted) return;

      final currentQuery = isStart
          ? startController.text.trim()
          : destinationController.text.trim();

      if (currentQuery != query) return;

      setState(() {
        if (isStart) {
          startSuggestions = results;
          searchingStart = false;
        } else {
          destinationSuggestions = results;
          searchingDestination = false;
        }
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        if (isStart) {
          searchingStart = false;
        } else {
          searchingDestination = false;
        }
      });

      showMessage('Could not search locations. Check internet.');
    }
  }

  // SELECT SEARCHED PLACE
  void selectPlace(PlaceSuggestion place, bool isStart) {
    setState(() {
      if (isStart) {
        startLocation = place.location;
        startController.text = place.name;
        startSuggestions = [];
      } else {
        if (isTracking) {
          showMessage('Stop the current journey before changing destination.');
          return;
        }

        destinationLocation = place.location;
        destinationController.text = place.name;
        destinationSuggestions = [];
        _arrivalPromptDismissed = false;
      }

      routePoints = [];
      distanceKm = null;
      durationMinutes = null;
    });

    _mapController.move(place.location, 14);
  }

  // GET CURRENT DEVICE LOCATION
  Future<void> useCurrentLocation() async {
    try {
      final enabled =
      await Geolocator.isLocationServiceEnabled();

      if (!enabled) {
        showMessage('Please enable your device location services.');
        return;
      }

      LocationPermission permission =
      await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        showMessage('Location permission is required.');
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (!mounted) return;

      final location = LatLng(
        position.latitude,
        position.longitude,
      );

      setState(() {
        currentLocation = location;
        startLocation = location;
        startController.text = 'Current Location';
        startSuggestions = [];
        routePoints = [];
        distanceKm = null;
        durationMinutes = null;
      });

      _mapController.move(location, 15);
    } catch (e) {
      if (!mounted) return;
      showMessage('Unable to get current location: $e');
    }
  }

  // CHECK IF USER HAS REACHED DESTINATION
  Future<void> checkDestinationArrival(Position position) async {
    if (!mounted ||
        !isTracking ||
        destinationLocation == null ||
        _arrivalPromptShowing ||
        _isCompletingJourney) {
      return;
    }

    final destination = destinationLocation!;

    final distance = Geolocator.distanceBetween(
      position.latitude,
      position.longitude,
      destination.latitude,
      destination.longitude,
    );

    if (distance > arrivalResetRadiusMeters) {
      _arrivalPromptDismissed = false;
      return;
    }

    if (distance > arrivalRadiusMeters ||
        _arrivalPromptDismissed) {
      return;
    }

    _arrivalPromptShowing = true;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          icon: const Icon(
            Icons.location_on,
            color: Colors.green,
            size: 45,
          ),
          title: const Text('Destination Reached?'),
          content: const Text(
            'You appear to be near your destination. '
                'Have you safely arrived?',
            textAlign: TextAlign.center,
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Not Yet'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Yes, I’ve Arrived'),
            ),
          ],
        );
      },
    );

    _arrivalPromptShowing = false;

    if (!mounted) return;

    if (confirmed == true) {
      await completeJourney();
    } else {
      _arrivalPromptDismissed = true;
    }
  }

  // COMPLETE JOURNEY
  Future<void> completeJourney() async {
    if (_isCompletingJourney || !isTracking) return;

    _isCompletingJourney = true;

    try {
      await _liveJourneyService.completeJourney();

      await locationSubscription?.cancel();
      locationSubscription = null;

      if (!mounted) return;

      setState(() {
        isTracking = false;
      });

      context.go('/arrived-safely');
    } catch (e) {
      _isCompletingJourney = false;

      if (!mounted) return;

      showMessage('Could not complete journey: $e');
    }
  }

  // START GPS TRACKING AND FIREBASE SHARING
  Future<void> startLiveTracking() async {
    if (isTracking) return;

    if (destinationLocation == null) {
      showMessage('Please select your destination first.');
      return;
    }

    try {
      final serviceEnabled =
      await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        showMessage('Please enable your device location services.');
        return;
      }

      LocationPermission permission =
      await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        showMessage('Location permission is required.');
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (!mounted) return;

      await _liveJourneyService.startSharing(position);

      if (!mounted) {
        await _liveJourneyService.stopSharing();
        return;
      }

      final initialLocation = LatLng(
        position.latitude,
        position.longitude,
      );

      setState(() {
        currentLocation = initialLocation;
        isTracking = true;
        _arrivalPromptDismissed = false;
      });

      _mapController.move(initialLocation, 16);

      locationSubscription = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 5,
        ),
      ).listen(
            (Position newPosition) {
          if (!mounted) return;

          final newLocation = LatLng(
            newPosition.latitude,
            newPosition.longitude,
          );

          setState(() {
            currentLocation = newLocation;
          });

          _mapController.move(newLocation, 16);

          if (!_isCompletingJourney) {
            _liveJourneyService
                .updateLocation(newPosition)
                .catchError((error) {
              if (mounted) {
                showMessage('Firebase location update failed.');
              }
            });

            unawaited(checkDestinationArrival(newPosition));
          }
        },
        onError: (error) {
          if (!mounted) return;

          stopLiveTracking();
          showMessage('GPS tracking error: $error');
        },
      );

      showMessage('Live journey sharing started!');
    } catch (e) {
      await locationSubscription?.cancel();
      locationSubscription = null;

      try {
        await _liveJourneyService.stopSharing();
      } catch (_) {}

      if (!mounted) return;

      setState(() {
        isTracking = false;
      });

      showMessage('Could not start tracking: $e');
    }
  }

  // STOP GPS TRACKING AND FIREBASE SHARING
  Future<void> stopLiveTracking() async {
    await locationSubscription?.cancel();
    locationSubscription = null;

    try {
      await _liveJourneyService.stopSharing();

      if (!mounted) return;

      setState(() {
        isTracking = false;
      });

      showMessage('Live journey sharing stopped.');
    } catch (e) {
      if (!mounted) return;

      showMessage('Could not stop Firebase sharing: $e');
    }
  }

  // GRANT LOCATION ACCESS
  Future<void> grantAccess() async {
    final uid = viewerUidController.text.trim();

    if (uid.isEmpty) {
      showMessage('Please enter a HerGuard UID.');
      return;
    }

    try {
      await _liveJourneyService.grantLocationAccess(uid);

      if (!mounted) return;

      viewerUidController.clear();
      showMessage('Location access granted successfully.');
    } catch (e) {
      if (!mounted) return;

      showMessage('Could not grant access: $e');
    }
  }

  // REVOKE LOCATION ACCESS
  Future<void> revokeAccess(String uid) async {
    try {
      await _liveJourneyService.revokeLocationAccess(uid);

      if (!mounted) return;

      showMessage('Location access revoked.');
    } catch (e) {
      if (!mounted) return;

      showMessage('Could not revoke access: $e');
    }
  }

  // MANAGE LOCATION ACCESS SHEET
  void showManageAccessSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            8,
            20,
            MediaQuery.of(sheetContext).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Manage Location Access',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Enter another HerGuard user UID to allow '
                      'them to view your live location while sharing '
                      'is active.',
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: viewerUidController,
                  decoration: const InputDecoration(
                    labelText: 'HerGuard User UID',
                    hintText: 'Enter user UID',
                    prefixIcon: Icon(Icons.person_outline),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: grantAccess,
                    icon: const Icon(Icons.lock_open),
                    label: const Text('Grant Location Access'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(14),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Users with access',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                StreamBuilder<DatabaseEvent>(
                  stream: _liveJourneyService.watchSharedUsers(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const Text(
                        'Could not load access list.',
                      );
                    }

                    if (snapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(),
                      );
                    }

                    final value = snapshot.data?.snapshot.value;

                    if (value == null || value is! Map) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'No users have location access yet.',
                        ),
                      );
                    }

                    final entries = value.entries
                        .where((entry) => entry.value == true)
                        .toList();

                    if (entries.isEmpty) {
                      return const Text(
                        'No users have location access yet.',
                      );
                    }

                    return Column(
                      children: entries.map((entry) {
                        final uid = entry.key.toString();

                        return Card(
                          child: ListTile(
                            leading: const CircleAvatar(
                              child: Icon(Icons.person),
                            ),
                            title: const Text('HerGuard User'),
                            subtitle: SelectableText(
                              uid,
                              style: const TextStyle(fontSize: 11),
                            ),
                            trailing: IconButton(
                              tooltip: 'Revoke access',
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),
                              onPressed: () async {
                                await revokeAccess(uid);
                              },
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
                const SizedBox(height: 12),
                const Text(
                  'You can revoke access at any time. '
                      'Revoking access prevents that user from '
                      'reading your live location.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // CALCULATE ROAD ROUTE USING OSRM
  Future<void> calculateRoute() async {
    if (startLocation == null ||
        destinationLocation == null) {
      showMessage(
        'Please select both locations from the suggestions.',
      );
      return;
    }

    setState(() {
      calculatingRoute = true;
      routePoints = [];
    });

    try {
      final start = startLocation!;
      final destination = destinationLocation!;

      final uri = Uri.https(
        'router.project-osrm.org',
        '/route/v1/driving/'
            '${start.longitude},${start.latitude};'
            '${destination.longitude},${destination.latitude}',
        {
          'overview': 'full',
          'geometries': 'geojson',
        },
      );

      final response = await http.get(
        uri,
        headers: {
          'User-Agent': 'HerGuard/1.0',
        },
      );

      if (response.statusCode != 200) {
        throw Exception('Route service unavailable.');
      }

      final data = jsonDecode(response.body);

      if (data['code'] != 'Ok' ||
          (data['routes'] as List).isEmpty) {
        throw Exception('No road route found.');
      }

      final route = data['routes'][0];

      final coordinates =
      route['geometry']['coordinates'] as List;

      final points = coordinates.map((coordinate) {
        return LatLng(
          (coordinate[1] as num).toDouble(),
          (coordinate[0] as num).toDouble(),
        );
      }).toList();

      if (!mounted) return;

      setState(() {
        routePoints = points;
        distanceKm =
            (route['distance'] as num).toDouble() / 1000;
        durationMinutes =
            (route['duration'] as num).toDouble() / 60;
      });

      if (points.isNotEmpty) {
        _mapController.fitCamera(
          CameraFit.bounds(
            bounds: LatLngBounds.fromPoints(points),
            padding: const EdgeInsets.all(45),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      showMessage('Could not calculate route: $e');
    } finally {
      if (mounted) {
        setState(() {
          calculatingRoute = false;
        });
      }
    }
  }

  // BUILD LOCATION SUGGESTIONS
  Widget buildSuggestions(
      List<PlaceSuggestion> suggestions,
      bool isStart,
      ) {
    if (suggestions.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      constraints: const BoxConstraints(maxHeight: 150),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.black12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: ListView.builder(
        shrinkWrap: true,
        itemCount: suggestions.length,
        itemBuilder: (context, index) {
          final place = suggestions[index];

          return ListTile(
            dense: true,
            leading: const Icon(
              Icons.location_on_outlined,
              color: AppColors.primary,
            ),
            title: Text(
              place.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            onTap: () => selectPlace(place, isStart),
          );
        },
      ),
    );
  }

  // BUILD LOCATION INPUT FIELD
  Widget buildLocationField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    required bool isStart,
  }) {
    final isSearching =
    isStart ? searchingStart : searchingDestination;

    final suggestions =
    isStart ? startSuggestions : destinationSuggestions;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: controller,
          onChanged: (value) {
            setState(() {
              if (isStart) {
                startLocation = null;
              } else {
                destinationLocation = null;
              }

              routePoints = [];
              distanceKm = null;
              durationMinutes = null;
            });

            searchPlaces(value, isStart);
          },
          decoration: InputDecoration(
            labelText: label,
            hintText: 'Search location...',
            prefixIcon: Icon(icon),
            suffixIcon: isSearching
                ? const Padding(
              padding: EdgeInsets.all(12),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                ),
              ),
            )
                : null,
            border: const OutlineInputBorder(),
          ),
        ),
        buildSuggestions(suggestions, isStart),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Safe Journey'),
        actions: [
          IconButton(
            tooltip: 'Manage Location Access',
            onPressed: showManageAccessSheet,
            icon: const Icon(Icons.manage_accounts_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                buildLocationField(
                  label: 'Starting Point',
                  controller: startController,
                  icon: Icons.my_location,
                  isStart: true,
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: useCurrentLocation,
                    icon: const Icon(Icons.gps_fixed),
                    label: const Text('Use Current Location'),
                  ),
                ),
                buildLocationField(
                  label: 'Destination',
                  controller: destinationController,
                  icon: Icons.location_on_outlined,
                  isStart: false,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed:
                    calculatingRoute ? null : calculateRoute,
                    icon: calculatingRoute
                        ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : const Icon(Icons.route),
                    label: Text(
                      calculatingRoute
                          ? 'Calculating Route...'
                          : 'Show Route',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(14),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: isTracking
                        ? stopLiveTracking
                        : startLiveTracking,
                    icon: Icon(
                      isTracking
                          ? Icons.stop_circle
                          : Icons.gps_fixed,
                    ),
                    label: Text(
                      isTracking
                          ? 'Stop Live Tracking'
                          : 'Start Live Tracking',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                      isTracking ? Colors.red : Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(14),
                    ),
                  ),
                ),
                if (distanceKm != null &&
                    durationMinutes != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment:
                    MainAxisAlignment.spaceEvenly,
                    children: [
                      Text(
                        '${distanceKm!.toStringAsFixed(2)} km',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${durationMinutes!.toStringAsFixed(0)} min',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: FlutterMap(
              mapController: _mapController,
              options: const MapOptions(
                initialCenter: defaultLocation,
                initialZoom: 12,
              ),
              children: [
                TileLayer(
                  urlTemplate:
                  'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.her_guard',
                ),
                if (routePoints.isNotEmpty)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: routePoints,
                        strokeWidth: 5,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                MarkerLayer(
                  markers: [
                    if (startLocation != null)
                      Marker(
                        point: startLocation!,
                        width: 45,
                        height: 45,
                        child: const Icon(
                          Icons.trip_origin,
                          color: Colors.green,
                          size: 35,
                        ),
                      ),
                    if (destinationLocation != null)
                      Marker(
                        point: destinationLocation!,
                        width: 45,
                        height: 45,
                        child: const Icon(
                          Icons.location_on,
                          color: Colors.red,
                          size: 40,
                        ),
                      ),
                    if (currentLocation != null)
                      Marker(
                        point: currentLocation!,
                        width: 45,
                        height: 45,
                        child: const Icon(
                          Icons.my_location,
                          color: Colors.blue,
                          size: 35,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.all(6),
            child: Text(
              'Map data © OpenStreetMap contributors | Routing: OSRM',
              style: TextStyle(fontSize: 10),
            ),
          ),
        ],
      ),
    );
  }
}

class PlaceSuggestion {
  final String name;
  final LatLng location;

  PlaceSuggestion({
    required this.name,
    required this.location,
  });

  factory PlaceSuggestion.fromJson(
      Map<String, dynamic> feature,
      ) {
    final properties =
    feature['properties'] as Map<String, dynamic>;

    final geometry =
    feature['geometry']['coordinates'] as List;

    final parts = [
      properties['name'],
      properties['street'],
      properties['city'],
      properties['state'],
      properties['country'],
    ]
        .where((value) =>
    value != null &&
        value.toString().trim().isNotEmpty)
        .map((value) => value.toString())
        .toSet()
        .toList();

    return PlaceSuggestion(
      name: parts.join(', '),
      location: LatLng(
        (geometry[1] as num).toDouble(),
        (geometry[0] as num).toDouble(),
      ),
    );
  }
}
