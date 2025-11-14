import 'package:flutter/material.dart';
import 'package:local_scout_app/main.dart';
import 'package:local_scout_app/screens/update_password_screen.dart';
import 'package:local_scout_app/screens/about_screen.dart'; // Import AboutScreen

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _deleteController = TextEditingController();
  bool _isDeleteButtonEnabled = false;

  void _showDeleteAccountDialog() {
    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Delete Account'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('This action is irreversible. All your submitted places, reviews, and favorites will be permanently deleted.'),
                  const SizedBox(height: 16),
                  Text('Please type "DELETE" to confirm.'),
                  TextField(
                    controller: _deleteController,
                    onChanged: (value) {
                      setDialogState(() {
                        _isDeleteButtonEnabled = (value == 'DELETE');
                      });
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: _isDeleteButtonEnabled
                      ? () async {
                          try {
                            await supabase.functions.invoke('delete-user');
                            // The user is now deleted, auth session is invalid.
                            // The stream in main.dart will handle navigation.
                            if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
                          } catch (error) {
                             if (mounted) {
                               ScaffoldMessenger.of(context).showSnackBar(
                                 SnackBar(content: Text('Failed to delete account: ${error.toString()}'))
                               );
                             }
                          }
                        }
                      : null,
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                  child: const Text('Delete'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: Colors.teal,
      ),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.lock),
            title: const Text('Change Password'),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const UpdatePasswordScreen()),
              );
            },
          ),
          const Divider(),
           ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('About'),
            onTap: () {
               Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const AboutScreen()),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: Icon(Icons.delete_forever, color: Colors.red.shade700),
            title: Text('Delete Account', style: TextStyle(color: Colors.red.shade700)),
            onTap: _showDeleteAccountDialog,
          ),
        ],
      ),
    );
  }
}