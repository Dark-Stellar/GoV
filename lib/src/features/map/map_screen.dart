// Fact check:
// 1. Importers/Callers: GoRouter / bottom navigation.
// 2. Affected API: Overpass API (via StationService) and Geolocator.
// 3. Data schemas: Station(id, name, LatLng location).
// 4. Verbatim user instruction: "there is no database and find station is not wroking fix that" / "yer based on current location"

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../../core/services/station_service.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  LatLng _center = const LatLng(23.8103, 90.4125); // Default to Dhaka, Bangladesh
  bool _loadingLocation = true;
  bool _loadingStations = false;
  String? _locationError;
  String? _stationError;
  List<Station> _stations = [];
  final MapController _mapController = MapController();
  final StationService _stationService = StationService();

  @override
  void initState() {
    super.initState();
    _determinePosition();
  }

  Future<void> _determinePosition() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _loadingLocation = false;
          _locationError = 'Location services are disabled.';
        });
        _fetchStations(_center);
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _loadingLocation = false;
            _locationError = 'Location permissions are denied.';
          });
          _fetchStations(_center);
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _loadingLocation = false;
          _locationError = 'Location permissions are permanently denied.';
        });
        _fetchStations(_center);
        return;
      }

      Position position = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      setState(() {
        _center = LatLng(position.latitude, position.longitude);
        _loadingLocation = false;
      });
      _mapController.move(_center, 15.0);
      _fetchStations(_center);
    } catch (e) {
      setState(() {
        _loadingLocation = false;
        _locationError = 'Could not get current location: $e';
      });
      _fetchStations(_center);
    }
  }

  Future<void> _fetchStations(LatLng center) async {
    setState(() {
      _loadingStations = true;
      _stationError = null;
    });
    try {
      final stations = await _stationService.getNearbyStations(center);
      if (!mounted) return;
      setState(() {
        _stations = stations;
        _loadingStations = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _stationError = 'Failed to load nearby stations: $e';
        _loadingStations = false;
      });
    }
  }

  void _showStationDetails(Station station) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.local_gas_station, color: Colors.blue, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    station.name,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Latitude: ${station.location.latitude.toStringAsFixed(4)}'),
            Text('Longitude: ${station.location.longitude.toStringAsFixed(4)}'),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  _mapController.move(station.location, 16.0);
                },
                icon: const Icon(Icons.map),
                label: const Text('Center on Map'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Stations & Map'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _fetchStations(_center),
            tooltip: 'Refresh Stations',
          ),
          IconButton(
            icon: const Icon(Icons.my_location),
            onPressed: _determinePosition,
            tooltip: 'My Location',
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _center,
              initialZoom: 14.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.gov.app',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _center,
                    width: 40,
                    height: 40,
                    child: const Icon(
                      Icons.my_location,
                      color: Colors.blue,
                      size: 32,
                    ),
                  ),
                  for (final station in _stations)
                    Marker(
                      point: station.location,
                      width: 40,
                      height: 40,
                      child: GestureDetector(
                        onTap: () => _showStationDetails(station),
                        child: const Icon(
                          Icons.local_gas_station,
                          color: Colors.red,
                          size: 36,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          if (_loadingLocation || _loadingStations)
            Positioned(
              top: 16,
              left: 0,
              right: 0,
              child: Center(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: 8),
                        Text(_loadingLocation ? 'Locating position...' : 'Finding fuel stations... (${_stations.length} found)'),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (_stationError != null)
            Positioned(
              bottom: 80,
              left: 16,
              right: 16,
              child: Card(
                color: Colors.orange[50],
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber, color: Colors.orange),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _stationError!,
                          style: const TextStyle(color: Colors.orange),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (_locationError != null)
            Positioned(
              bottom: 24,
              left: 16,
              right: 16,
              child: Card(
                color: Colors.red[50],
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.red),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _locationError!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

