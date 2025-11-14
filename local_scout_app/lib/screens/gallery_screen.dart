import 'package:flutter/material.dart';
import 'package:local_scout_app/main.dart';
import 'package:local_scout_app/screens/place_details_screen.dart';

class GalleryScreen extends StatelessWidget {
  const GalleryScreen({super.key});

  Future<List<Map<String, dynamic>>> _fetchPlacesWithImages() {
    // Fetch only the columns we need for the gallery
    return supabase.from('places').select('id, name, image_url');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Photo Gallery'),
        backgroundColor: Colors.teal,
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _fetchPlacesWithImages(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No images have been submitted yet.'));
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error.toString()}'));
          }

          final places = snapshot.data!;

          return GridView.builder(
            padding: const EdgeInsets.all(4.0),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, // 2 columns
              crossAxisSpacing: 4.0,
              mainAxisSpacing: 4.0,
            ),
            itemCount: places.length,
            itemBuilder: (context, index) {
              final place = places[index];
              final imageUrl = place['image_url'];

              if (imageUrl == null) {
                return const Card(child: Center(child: Icon(Icons.broken_image)));
              }

              return GridTile(
                footer: GridTileBar(
                  backgroundColor: Colors.black54,
                  title: Text(place['name']),
                ),
                child: GestureDetector(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => PlaceDetailsScreen(placeId: place['id']),
                      ),
                    );
                  },
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return const Center(child: CircularProgressIndicator());
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}