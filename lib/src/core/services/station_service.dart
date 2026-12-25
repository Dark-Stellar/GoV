import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

// Fact check:
// 1. Called by: C:\coding\Git\GoV\lib\src\features\map\map_screen.dart
// 2. No existing file found searching for 'StationService' or 'overpass'.
// 3. Data structure: Station(id, name, LatLng location).
// 4. Verbatim user instruction: "yer based on current location"

class Station {
  final String id;
  final String name;
  final LatLng location;

  Station({required this.id, required this.name, required this.location});

  factory Station.fromJson(Map<String, dynamic> json) {
    // Overpass sometimes returns 'center' object for 'way' elements
    final lat = json['lat'] ?? json['center']['lat'];
    final lon = json['lon'] ?? json['center']['lon'];
    return Station(
      id: json['id'].toString(),
      name: json['tags']?['name'] ?? 'Unknown Station',
      location: LatLng(lat, lon),
    );
  }
}

class StationService {
  Future<List<Station>> getNearbyStations(LatLng center) async {
    final url = Uri.parse('https://overpass-api.de/api/interpreter');
    // Query for fuel stations within 5km of the user's current location
    final query = '''
      [out:json][timeout:25];
      (
        node["amenity"="fuel"](around:5000,${center.latitude},${center.longitude});
        way["amenity"="fuel"](around:5000,${center.latitude},${center.longitude});
      );
      out center;
    ''';

    final response = await http.post(url, body: {'data': query});
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final List elements = data['elements'];
      return elements.map((e) => Station.fromJson(e)).toList();
    } else {
      throw Exception('Failed to load stations: ${response.statusCode}');
    }
  }
}
