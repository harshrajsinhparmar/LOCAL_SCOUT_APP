import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:local_scout_app/main.dart';
import 'package:local_scout_app/screens/add_place_screen.dart';
import 'package:local_scout_app/screens/place_details_screen.dart';
import 'package:local_scout_app/screens/profile_screen.dart';
import 'package:local_scout_app/screens/search_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final MapController _mapController = MapController();
  final _placesStream = supabase.from('places').stream(primaryKey: ['id']);
  LatLng? _currentUserPosition; // To store the user's live location

  @override
  void initState() {
    super.initState();
    _centerOnUserLocation();
  }

  Future<void> _centerOnUserLocation() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return;
      }
    }
    try {
      final Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      final userLatLng = LatLng(position.latitude, position.longitude);

      // Update state to show the blue pin
      if (mounted) {
        setState(() {
          _currentUserPosition = userLatLng;
        });
      }

      _mapController.move(userLatLng, 16.0);
    } catch (e) {
      print("Error getting location: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Local Scout"),
        backgroundColor: Colors.teal,
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
               Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const SearchScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const ProfileScreen()),
              );
            },
          ),
          IconButton(icon: const Icon(Icons.my_location), onPressed: _centerOnUserLocation),
          IconButton(icon: const Icon(Icons.logout), onPressed: () => supabase.auth.signOut()),
        ],
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _placesStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error.toString()}'));
          }
          
          final places = snapshot.data ?? [];
          final markers = places.map((place) {
            return Marker(
              width: 80.0,
              height: 80.0,
              point: LatLng(place['latitude'], place['longitude']),
              child: GestureDetector(
                onTap: () => Navigator.push(context, MaterialPageRoute(
                  builder: (_) => PlaceDetailsScreen(placeId: place['id']),
                )),
                child: Tooltip(
                  message: place['name'],
                  child: const Icon(Icons.location_pin, color: Colors.red, size: 40.0),
                ),
              ),
            );
          }).toList();

          // Add the user's live location marker to the list
          if (_currentUserPosition != null) {
            markers.add(
              Marker(
                width: 80.0,
                height: 80.0,
                point: _currentUserPosition!,
                child: const Icon(
                  Icons.person_pin_circle,
                  color: Colors.blueAccent,
                  size: 40.0,
                ),
              ),
            );
          }

          return _buildMap(markers);
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          // Pass the user's current location to the AddPlaceScreen
          Navigator.push(context, MaterialPageRoute(
            builder: (_) => AddPlaceScreen(initialCenter: _currentUserPosition),
          ));
        },
        label: const Text('Add Place'),
        icon: const Icon(Icons.add_location_alt_outlined),
        backgroundColor: Colors.teal,
      ),
    );
  }

  Widget _buildMap(List<Marker> markers) {
    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: LatLng(23.0225, 72.5714),
        initialZoom: 14.0,
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.local_scout_app',
        ),
        MarkerLayer(markers: markers),
      ],
    );
  }
}