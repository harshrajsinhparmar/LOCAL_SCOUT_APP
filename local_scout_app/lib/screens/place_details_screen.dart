import 'package:flutter/material.dart';
import 'package:local_scout_app/main.dart';
import 'package:local_scout_app/screens/add_review_screen.dart';
import 'package:local_scout_app/screens/edit_place_screen.dart';
import 'package:local_scout_app/screens/place_reviews_screen.dart';
import 'package:url_launcher/url_launcher.dart';

class PlaceDetailsScreen extends StatefulWidget {
  final int placeId;
  const PlaceDetailsScreen({super.key, required this.placeId});

  @override
  State<PlaceDetailsScreen> createState() => _PlaceDetailsScreenState();
}

class _PlaceDetailsScreenState extends State<PlaceDetailsScreen> {
  late Future<Map<String, dynamic>> _dataFuture;
  bool _isFavorited = false;
  bool _isLoadingFavorite = true;

  @override
  void initState() {
    super.initState();
    _dataFuture = _fetchData();
    _checkIfFavorited();
  }

  Future<void> _checkIfFavorited() async {
    try {
      final userId = supabase.auth.currentUser!.id;
      final response = await supabase
          .from('favorites')
          .select()
          .eq('user_id', userId)
          .eq('place_id', widget.placeId)
          .limit(1);
      if (mounted) {
        setState(() {
          _isFavorited = response.isNotEmpty;
          _isLoadingFavorite = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _isLoadingFavorite = false; });
    }
  }

  Future<void> _toggleFavorite() async {
    setState(() { _isLoadingFavorite = true; });
    final userId = supabase.auth.currentUser!.id;
    if (_isFavorited) {
      await supabase
          .from('favorites')
          .delete()
          .eq('user_id', userId)
          .eq('place_id', widget.placeId);
    } else {
      await supabase
          .from('favorites')
          .insert({'user_id': userId, 'place_id': widget.placeId});
    }
    _checkIfFavorited();
  }

  Future<Map<String, dynamic>> _fetchData() async {
    final placeData = await supabase.from('places').select().eq('id', widget.placeId).single();
    final reviewsData = await supabase.from('reviews').select('rating').eq('place_id', widget.placeId);
    final imagesData = await supabase.from('place_images').select('image_url').eq('place_id', widget.placeId);
    
    double avgRating = 0;
    if (reviewsData.isNotEmpty) {
      double total = 0;
      for (var review in reviewsData) {
        total += review['rating'];
      }
      avgRating = total / reviewsData.length;
    }

    return {
      'place': placeData,
      'reviews': reviewsData,
      'avgRating': avgRating,
      'images': imagesData,
    };
  }
  
  void _refreshData() {
    setState(() {
      _dataFuture = _fetchData();
    });
  }

  Future<void> _launchMaps(double lat, double lng) async {
    final Uri googleMapsUrl = Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
    if (await canLaunchUrl(googleMapsUrl)) {
      await launchUrl(googleMapsUrl, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open maps.'))
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = supabase.auth.currentUser?.id;

    return Scaffold(
      body: FutureBuilder<Map<String, dynamic>>(
        future: _dataFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data == null) {
            return const Center(child: Text('Place not found.'));
          }
          if (snapshot.hasError) {
            return Center(child: Text(snapshot.error.toString()));
          }

          final data = snapshot.data!;
          final place = data['place'];
          final reviews = data['reviews'];
          final double avgRating = data['avgRating'];
          final bool isOwner = currentUserId == place['user_id'];
          final allImages = [
            {'image_url': place['image_url']}, // Add the cover image first
            ...data['images'] // Add the rest of the gallery images
          ];

          return CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 250.0,
                pinned: true,
                backgroundColor: Colors.teal,
                title: Text(place['name']),
                flexibleSpace: FlexibleSpaceBar(
                  background: place['image_url'] != null
                      ? Image.network(
                          place['image_url'],
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => const Icon(Icons.broken_image, size: 100),
                        )
                      : Container(color: Colors.grey),
                ),
                actions: [
                  if (_isLoadingFavorite)
                    const Padding(padding: EdgeInsets.all(16.0), child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.0)))
                  else
                    IconButton(
                      icon: Icon(_isFavorited ? Icons.favorite : Icons.favorite_border, color: _isFavorited ? Colors.redAccent : Colors.white),
                      onPressed: _toggleFavorite,
                    ),
                  if (isOwner)
                    IconButton(
                      icon: const Icon(Icons.edit),
                      onPressed: () {
                        Navigator.of(context).push(MaterialPageRoute(
                          builder: (context) => EditPlaceScreen(placeData: place),
                        )).then((_) => _refreshData());
                      },
                    ),
                  if (isOwner)
                    IconButton(
                      icon: const Icon(Icons.delete),
                      onPressed: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Delete Place?'),
                            content: const Text('This action cannot be undone.'),
                            actions: [
                              TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
                              TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Delete')),
                            ],
                          ),
                        );

                        if (confirm == true) {
                          try {
                            await supabase.from('places').delete().eq('id', widget.placeId);
                            if (context.mounted) Navigator.of(context).pop();
                          } catch (error) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Failed to delete: ${error.toString()}')),
                              );
                            }
                          }
                        }
                      },
                    ),
                ],
              ),
              SliverList(
                delegate: SliverChildListDelegate([
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              avgRating.toStringAsFixed(1),
                              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(width: 8),
                            ...List.generate(5, (index) {
                              return Icon(
                                index < avgRating.round() ? Icons.star : Icons.star_border,
                                color: Colors.amber,
                              );
                            }),
                            const SizedBox(width: 8),
                            Text('(${reviews.length} reviews)'),
                          ],
                        ),
                        const Divider(height: 32),
                        if (allImages.length > 1)
                          SizedBox(
                            height: 100,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: allImages.length,
                              itemBuilder: (ctx, index) => Padding(
                                padding: const EdgeInsets.only(right: 8.0),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.network(
                                    allImages[index]['image_url'],
                                    fit: BoxFit.cover,
                                    width: 100,
                                    height: 100,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        if (allImages.length > 1) const Divider(height: 32),
                        Text(place['description'], style: const TextStyle(fontSize: 16, height: 1.5)),
                        const Divider(height: 32),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ElevatedButton.icon(
                              icon: const Icon(Icons.directions),
                              label: const Text('Get Directions'),
                              onPressed: () => _launchMaps(place['latitude'], place['longitude']),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.teal,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                ElevatedButton(
                                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PlaceReviewsScreen(placeId: widget.placeId))).then((_) => _refreshData()),
                                  child: const Text('View All Reviews'),
                                ),
                                ElevatedButton(
                                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => AddReviewScreen(placeId: widget.placeId))).then((_) => _refreshData()),
                                  child: const Text('Add Your Review'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ]),
              ),
            ],
          );
        },
      ),
    );
  }
}