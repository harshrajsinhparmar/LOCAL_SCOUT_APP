import 'package:flutter/material.dart';
import 'package:local_scout_app/main.dart'; // Import to get the supabase client
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  var _isLoginMode = true;
  var _enteredEmail = '';
  var _enteredPassword = '';
  var _isLoading = false;

  void _submit() async {
    final isValid = _formKey.currentState!.validate();
    if (!isValid) return;
    _formKey.currentState!.save();

    setState(() { _isLoading = true; });

    try {
      if (_isLoginMode) {
        await supabase.auth.signInWithPassword(
          email: _enteredEmail,
          password: _enteredPassword,
        );
      } else {
        await supabase.auth.signUp(
          email: _enteredEmail,
          password: _enteredPassword,
        );
      }
    } on AuthException catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(error.message),
        backgroundColor: Theme.of(context).colorScheme.error,
      ));
    } catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('An unexpected error occurred.'),
        backgroundColor: Theme.of(context).colorScheme.error,
      ));
    }

    if (mounted) {
      setState(() { _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.teal,
      body: Center(
        child: Card(
          margin: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    key: const ValueKey('email'),
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email Address'),
                    validator: (v) => (v == null || !v.contains('@')) ? 'Please enter a valid email.' : null,
                    onSaved: (v) { _enteredEmail = v!; },
                  ),
                  TextFormField(
                    key: const ValueKey('password'),
                    decoration: const InputDecoration(labelText: 'Password'),
                    obscureText: true,
                    validator: (v) => (v == null || v.length < 6) ? 'Password must be at least 6 characters.' : null,
                    onSaved: (v) { _enteredPassword = v!; },
                  ),
                  const SizedBox(height: 12),
                  if (_isLoading) const CircularProgressIndicator(),
                  if (!_isLoading) ElevatedButton(onPressed: _submit, child: Text(_isLoginMode ? 'Login' : 'Signup')),
                  if (!_isLoading) TextButton(
                    onPressed: () => setState(() { _isLoginMode = !_isLoginMode; }),
                    child: Text(_isLoginMode ? 'Create new account' : 'I already have an account'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}