import 'package:flutter/material.dart';
import 'package:local_scout_app/main.dart';
import 'package:local_scout_app/screens/place_details_screen.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  late Future<List<Map<String, dynamic>>> _favoritesFuture;

  @override
  void initState() {
    super.initState();
    _favoritesFuture = _fetchFavorites();
  }

  Future<List<Map<String, dynamic>>> _fetchFavorites() async {
    final userId = supabase.auth.currentUser!.id;
    // First, get the IDs of the favorite places
    final favoriteIdsResponse = await supabase
        .from('favorites')
        .select('place_id')
        .eq('user_id', userId);

    final placeIds = favoriteIdsResponse.map((fav) => fav['place_id']).toList();

    if (placeIds.isEmpty) {
      return [];
    }

    // Now, fetch the full details for those places
    return supabase.from('places').select().filter('id', 'in', placeIds);
  }

  Future<void> _refresh() async {
    setState(() {
      _favoritesFuture = _fetchFavorites();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Favorites'),
        backgroundColor: Colors.teal,
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _favoritesFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Center(
                  child: Text('You have no favorite places yet.'));
            }
            if (snapshot.hasError) {
              return Center(child: Text('Error: ${snapshot.error.toString()}'));
            }

            final favPlaces = snapshot.data!;

            return ListView.builder(
              itemCount: favPlaces.length,
              itemBuilder: (context, index) {
                final place = favPlaces[index];
                final imageUrl = place['image_url'];

                return Card(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundImage:
                          imageUrl != null ? NetworkImage(imageUrl) : null,
                      child: imageUrl == null
                          ? const Icon(Icons.location_pin)
                          : null,
                    ),
                    title: Text(place['name']),
                    onTap: () {
                      Navigator.of(context).push(MaterialPageRoute(
                        builder: (context) =>
                            PlaceDetailsScreen(placeId: place['id']),
                      ));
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