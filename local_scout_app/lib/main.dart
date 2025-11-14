import 'package:flutter/material.dart';
import 'package:local_scout_app/screens/auth_screen.dart';
import 'package:local_scout_app/screens/home_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    // PASTE YOUR URL AND ANON KEY HERE
    url: 'https://ykbdebpoeacuufpcpbas.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InlrYmRlYnBvZWFjdXVmcGNwYmFzIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTk2NDU5MTcsImV4cCI6MjA3NTIyMTkxN30.Y0IlBQ4dp_drDuTXGSVkXRiedoiPSuzdelpuTQ1IlTk',
  );
  runApp(const MyApp());
}

// Helper variable
final supabase = Supabase.instance.client;

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Local Scout',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.teal),
      home: StreamBuilder(
        stream: supabase.auth.onAuthStateChange,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          final session = snapshot.data?.session;
          if (session != null) {
            return const HomeScreen();
          }
          return const AuthScreen();
        },
      ),
    );
  }
}