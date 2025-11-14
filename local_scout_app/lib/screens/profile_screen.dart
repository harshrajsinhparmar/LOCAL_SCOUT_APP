import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:local_scout_app/main.dart';
import 'package:local_scout_app/screens/my_places_screen.dart';
import 'package:local_scout_app/screens/gallery_screen.dart';
import 'package:local_scout_app/screens/settings_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:local_scout_app/screens/favorites_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _usernameController = TextEditingController();
  String? _avatarUrl;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _getProfile();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    super.dispose();
  }

  Future<void> _getProfile() async {
    setState(() { _isLoading = true; });
    try {
      final userId = supabase.auth.currentUser!.id;
      final data = await supabase
          .from('profiles')
          .select('username, avatar_url')
          .eq('id', userId)
          .single();
      if (mounted) {
        setState(() {
          _usernameController.text = data['username'] ?? '';
          _avatarUrl = data['avatar_url'];
        });
      }
    } catch (error) {
      // It's okay if there's an error, means no profile/avatar yet.
    } finally {
      if (mounted) setState(() { _isLoading = false; });
    }
  }

  Future<void> _updateProfile() async {
    setState(() { _isLoading = true; });
    try {
      final userId = supabase.auth.currentUser!.id;
      final username = _usernameController.text.trim();
      await supabase.from('profiles').update({
        'username': username,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', userId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully!'))
        );
      }
    } catch(error) {
       if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error updating profile: ${error.toString()}')));
      }
    } finally {
      if (mounted) setState(() { _isLoading = false; });
    }
  }

  Future<void> _uploadAvatar() async {
    final picker = ImagePicker();
    final imageFile = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 300,
      maxHeight: 300,
    );
    if (imageFile == null) return;
    
    setState(() { _isLoading = true; });

    try {
      final userId = supabase.auth.currentUser!.id;
      final bytes = await imageFile.readAsBytes();
      final fileExt = imageFile.path.split('.').last;
      final fileName = '$userId.$fileExt';
      final filePath = fileName;

      await supabase.storage.from('avatars').uploadBinary(
        filePath,
        bytes,
        fileOptions: const FileOptions(cacheControl: '3600', upsert: true),
      );
      
      final imageUrlResponse = supabase.storage.from('avatars').getPublicUrl(filePath);

      final cacheBustedUrl = '$imageUrlResponse?t=${DateTime.now().millisecondsSinceEpoch}';

      await supabase.from('profiles').update({
        'avatar_url': cacheBustedUrl,
      }).eq('id', userId);

      if (mounted) {
        setState(() {
          _avatarUrl = cacheBustedUrl;
        });
      }

    } catch (error) {
       if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error uploading avatar: ${error.toString()}')));
      }
    } finally {
      if (mounted) setState(() { _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final userEmail = supabase.auth.currentUser?.email ?? 'No email found';

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        backgroundColor: Colors.teal,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Stack(
                      children: [
                        CircleAvatar(
                          radius: 50,
                          backgroundColor: Colors.grey.shade300,
                          backgroundImage: _avatarUrl != null ? NetworkImage(_avatarUrl!) : null,
                          child: _avatarUrl == null
                              ? const Icon(Icons.person, size: 50, color: Colors.white)
                              : null,
                        ),
                        Positioned(
                          bottom: -10,
                          right: -10,
                          child: IconButton(
                            icon: const CircleAvatar(
                                radius: 18,
                                backgroundColor: Colors.white,
                                child: Icon(Icons.edit, size: 20, color: Colors.teal)),
                            onPressed: _uploadAvatar,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _usernameController,
                      decoration: const InputDecoration(labelText: 'Username'),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      userEmail,
                      style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _updateProfile,
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
                      child: const Text('Save Profile'),
                    ),
                    const SizedBox(height: 40),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (context) => const MyPlacesScreen()),
                        );
                      },
                      icon: const Icon(Icons.location_on),
                      label: const Text('View My Submitted Places'),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (context) => const GalleryScreen()),
                        );
                      },
                      icon: const Icon(Icons.photo_library),
                      label: const Text('View Photo Gallery'),
                    ),
                     const SizedBox(height: 10),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (context) => const FavoritesScreen()),
                        );
                      },
                      icon: const Icon(Icons.favorite),
                      label: const Text('View My Favorites'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}