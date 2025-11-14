import 'package:flutter/material.dart';
import 'package:local_scout_app/main.dart';

class PlaceReviewsScreen extends StatelessWidget {
  final int placeId;
  const PlaceReviewsScreen({super.key, required this.placeId});

  Future<List<Map<String, dynamic>>> _fetchReviews() async {
    // TEMPORARY: We are ONLY fetching from the 'reviews' table to test.
    return await supabase
        .from('reviews')
        .select() // Simplified query
        .eq('place_id', placeId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('All Reviews'),
        backgroundColor: Colors.teal,
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _fetchReviews(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No reviews for this place yet.'));
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error.toString()}'));
          }

          final reviews = snapshot.data!;

          return ListView.builder(
            padding: const EdgeInsets.all(8.0),
            itemCount: reviews.length,
            itemBuilder: (context, index) {
              final review = reviews[index];

              // TEMPORARY: Displaying only the review, not the profile info.
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: List.generate(5, (starIndex) {
                          return Icon(
                            starIndex < review['rating'] ? Icons.star : Icons.star_border,
                            color: Colors.amber,
                            size: 20,
                          );
                        }),
                      ),
                      const SizedBox(height: 8),
                      Text(review['comment']),
                    ],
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