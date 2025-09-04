import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'page_connexion.dart'; // ta page AuthPage
// ignore: unused_import
import 'package:syncfusion_flutter_core/core.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialisation de la localisation des dates
  await initializeDateFormatting('fr_FR', null);

  // Initialisation de Supabase
  try {
    await Supabase.initialize(
      url: 'https://ctocrtatnaghtimxuixu.supabase.co', // URL Supabase correcte
      anonKey:
          'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImN0b2NydGF0bmFnaHRpbXh1aXh1Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTQ5MTIzNzIsImV4cCI6MjA3MDQ4ODM3Mn0.pNyM3jLRVbrxusmVP99hupDDG-mKu0BaTbbZGRDPrjU',
    );
    debugPrint("✅ Supabase initialisé avec succès");
  } catch (e, stack) {
    debugPrint("❌ Erreur lors de l'initialisation de Supabase : $e");
    debugPrint("$stack");
  }

  // Lancement de l'application
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'irrigation_app',
      theme: ThemeData(primarySwatch: Colors.green),
      debugShowCheckedModeBanner: false,
      home: const AuthPage(), // ta page de connexion
    );
  }
}
