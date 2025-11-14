import 'package:flutter/material.dart';
import 'package:local_scout_app/main.dart';
import 'package:local_scout_app/screens/place_details_screen.dart';

class MyPlacesScreen extends StatefulWidget {
  const MyPlacesScreen({super.key});

  @override
  State<MyPlacesScreen> createState() => _MyPlacesScreenState();
}

class _MyPlacesScreenState extends State<MyPlacesScreen> {
  late Future<List<Map<String, dynamic>>> _myPlacesFuture;

  @override
  void initState() {
    super.initState();
    _myPlacesFuture = _fetchMyPlaces();
  }

  Future<List<Map<String, dynamic>>> _fetchMyPlaces() {
    final userId = supabase.auth.currentUser!.id;
    return supabase.from('places').select().eq('user_id', userId);
  }

  Future<void> _refresh() async {
    setState(() {
      _myPlacesFuture = _fetchMyPlaces();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Places'),
        backgroundColor: Colors.teal,
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _myPlacesFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Center(
                  child: Text('You have not submitted any places yet.'));
            }
            if (snapshot.hasError) {
              return Center(child: Text('Error: ${snapshot.error.toString()}'));
            }

            final myPlaces = snapshot.data!;

            return ListView.builder(
              itemCount: myPlaces.length,
              itemBuilder: (context, index) {
                final place = myPlaces[index];
                return Card(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundImage: NetworkImage(place['image_url']),
                    ),
                    title: Text(place['name']),
                    subtitle: Text(
                      place['description'],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) =>
                              PlaceDetailsScreen(placeId: place['id']),
                        ),
                      );
                    },
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}