import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:local_scout_app/main.dart';
import 'package:flutter_map/flutter_map.dart';

class AddPlaceScreen extends StatefulWidget {
  final LatLng? initialCenter;
  const AddPlaceScreen({super.key, this.initialCenter});

  @override
  State<AddPlaceScreen> createState() => _AddPlaceScreenState();
}

class _AddPlaceScreenState extends State<AddPlaceScreen> {
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  LatLng? _pinnedLocation;
  final List<XFile> _selectedImages = [];
  var _isSaving = false;

  Future<void> _pickImages() async {
    final picker = ImagePicker();
    // Use pickMultiImage to select multiple images from the gallery
    final imageFiles = await picker.pickMultiImage(maxWidth: 600);
    if (imageFiles.isEmpty) return;

    setState(() {
      _selectedImages.addAll(imageFiles);
    });
  }

  Future<void> _savePlace() async {
    final name = _nameController.text.trim();
    final description = _descriptionController.text.trim();
    final user = supabase.auth.currentUser;

    if (name.isEmpty ||
        description.isEmpty ||
        _pinnedLocation == null ||
        _selectedImages.isEmpty ||
        user == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Please fill all fields, pin a location, and add at least one photo.')));
      return;
    }

    setState(() { _isSaving = true; });

    try {
      // 1. Upload the first image to get the cover image URL
      final firstImage = _selectedImages.first;
      final firstImageBytes = await firstImage.readAsBytes();
      final firstImageExt = firstImage.path.split('.').last;
      final firstImageName = '${DateTime.now().toIso8601String()}-cover.$firstImageExt';
      await supabase.storage.from('place_images').uploadBinary(firstImageName, firstImageBytes);
      final coverImageUrl = supabase.storage.from('place_images').getPublicUrl(firstImageName);

      // 2. Insert the place and get its new ID
      final newPlace = await supabase.from('places').insert({
        'name': name,
        'description': description,
        'latitude': _pinnedLocation!.latitude,
        'longitude': _pinnedLocation!.longitude,
        'image_url': coverImageUrl, // Use the first image as the main one
        'user_id': user.id,
      }).select('id').single();
      final placeId = newPlace['id'];

      // 3. Upload the rest of the images and link them to the new place ID
      if (_selectedImages.length > 1) {
        for (int i = 1; i < _selectedImages.length; i++) {
          final image = _selectedImages[i];
          final imageBytes = await image.readAsBytes();
          final imageExt = image.path.split('.').last;
          final imageName = '${DateTime.now().toIso8601String()}-gallery-$i.$imageExt';
          
          await supabase.storage.from('place_images').uploadBinary(imageName, imageBytes);
          final imageUrl = supabase.storage.from('place_images').getPublicUrl(imageName);

          await supabase.from('place_images').insert({
            'place_id': placeId,
            'image_url': imageUrl,
          });
        }
      }

      if (mounted) Navigator.of(context).pop();
    } catch (error) {
       if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to save place: ${error.toString()}')));
      }
    } finally {
       if (mounted) setState(() { _isSaving = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pin a New Gem'),
        backgroundColor: Colors.teal,
        actions: [
          if (_isSaving)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: CircularProgressIndicator(color: Colors.white),
            )
          else
            IconButton(
              icon: const Icon(Icons.save),
              onPressed: _savePlace,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Place Name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _descriptionController,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              height: 150,
              decoration: BoxDecoration(border: Border.all(width: 1, color: Colors.grey)),
              alignment: Alignment.center,
              child: _selectedImages.isEmpty
                  ? const Text('No Images Selected')
                  : GridView.builder(
                      padding: const EdgeInsets.all(4),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        crossAxisSpacing: 4,
                        mainAxisSpacing: 4,
                      ),
                      itemCount: _selectedImages.length,
                      itemBuilder: (ctx, index) => Image.file(
                        File(_selectedImages[index].path),
                        fit: BoxFit.cover,
                      ),
                    ),
            ),
            TextButton.icon(
              icon: const Icon(Icons.photo_library),
              label: const Text('Select Images from Gallery'),
              onPressed: _pickImages,
            ),
            const SizedBox(height: 10),
            const Center(child: Text('Tap on the map to pin a location', style: TextStyle(fontWeight: FontWeight.bold))),
            const SizedBox(height: 8),
            Container(
              height: 200,
              decoration: BoxDecoration(border: Border.all(color: Colors.grey)),
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: widget.initialCenter ?? const LatLng(23.0225, 72.5714),
                  initialZoom: 14.0,
                  onTap: (tapPosition, point) {
                    setState(() { _pinnedLocation = point; });
                  },
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.local_scout_app',
                  ),
                  if (_pinnedLocation != null)
                    MarkerLayer(
                      markers: [
                        Marker(
                          width: 80.0,
                          height: 80.0,
                          point: _pinnedLocation!,
                          child: const Icon(Icons.location_pin, color: Colors.red, size: 40.0),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}