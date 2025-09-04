import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'page_historique.dart';
import 'page_notifications.dart';
import 'page_configuration.dart';

class AccueilPage extends StatefulWidget {
  const AccueilPage({super.key});

  @override
  State<AccueilPage> createState() => _AccueilPageState();
}

class _AccueilPageState extends State<AccueilPage> {
  String _heure = "";
  String _temperature = "--°C";
  String pompeState = "OFF";
  int humidite = 0;
  int seuil = 50;
  int _selectedIndex = 0;

  // --- Nouveau : type de plante et image ---
  String planteType = "Aucune plante sélectionnée";
  String planteImage =
      "assets/place_holder/plantes_defaut.jpg"; // image par défaut

  final supabase = Supabase.instance.client;
  Timer? _heureTimer;
  Timer? _dataTimer;

  @override
  void initState() {
    super.initState();
    _updateHeure();
    _heureTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _updateHeure(),
    );
    _fetchData();
    _dataTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _fetchData(),
    );
  }

  @override
  void dispose() {
    _heureTimer?.cancel();
    _dataTimer?.cancel();
    super.dispose();
  }

  void _updateHeure() {
    final maintenant = DateTime.now();
    setState(() {
      _heure =
          "${maintenant.hour.toString().padLeft(2, '0')}:${maintenant.minute.toString().padLeft(2, '0')}";
    });
  }

  Future<void> _fetchData() async {
    try {
      final res = await supabase
          .from("capteurs")
          .select()
          .limit(1)
          .order("id", ascending: false);

      if (res.isNotEmpty) {
        setState(() {
          _temperature = "${res[0]['temperature']}°C";
          humidite = res[0]['humidite'];
          pompeState = res[0]['pompe'] == true ? "ON" : "OFF";
        });
      }

      final configRes = await supabase
          .from("configuration")
          .select("seuil, type_plante, image_plante")
          .order("created_at", ascending: false)
          .limit(1);

      if (configRes.isNotEmpty) {
        setState(() {
          seuil = configRes[0]['seuil'];
          planteType = configRes[0]['type_plante'] ?? "Plante inconnue";
          planteImage =
              configRes[0]['image_plante'] ??
              "assets/place_holder/plantes_defaut.jpg";
        });
      }
    } catch (e) {
      debugPrint("Erreur récupération Supabase : $e");
    }
  }

  void _onItemTapped(int index) {
    if (index == _selectedIndex) return;
    setState(() => _selectedIndex = index);

    switch (index) {
      case 0:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const AccueilPage()),
        );
        break;
      case 1:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HistoriquePage()),
        );
        break;
      case 2:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const NotificationsPage()),
        );
        break;
      case 3:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const ConfigurationPage()),
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],

      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchData, // ✅ pull-to-refresh
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              children: [
                // --- Bande verte modernisée ---
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 36,
                  ),
                  decoration: BoxDecoration(
                    color: const Color.fromARGB(255, 38, 112, 42),
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(23), // moins arrondi
                      bottomRight: Radius.circular(23),
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 6,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: const [
                      Icon(
                        FontAwesomeIcons.house,
                        color: Colors.white,
                        size: 28,
                      ),
                      SizedBox(width: 12),
                      Text(
                        "ACCUEIL",
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 2,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // --- Heure & Température réduites ---
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _heure,
                        style: const TextStyle(
                          fontSize: 26, // taille réduite
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      Text(
                        _temperature,
                        style: const TextStyle(
                          fontSize: 24, // taille réduite
                          fontWeight: FontWeight.w600,
                          color: Colors.deepOrange,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // --- Cartes infos ---
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: _buildInfoCard(
                          "Température",
                          _temperature,
                          FontAwesomeIcons.temperatureHalf,
                          Colors.orange,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildInfoCard(
                          "Humidité",
                          "$humidite%",
                          FontAwesomeIcons.water,
                          humidite > seuil ? Colors.green : Colors.redAccent,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildInfoCard(
                          "Pompe",
                          pompeState,
                          FontAwesomeIcons.faucet,
                          pompeState == "ON" ? Colors.green : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // --- Nouvelle grande case pour la plante ---
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 8,
                          offset: Offset(2, 2),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          planteType,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.asset(
                            planteImage,
                            height: 150,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),

      // --- Navigation ---
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: Colors.green,
        unselectedItemColor: Colors.grey,
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Accueil"),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: "Historique",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.notifications),
            label: "Notifications",
          ),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: "Config"),
        ],
      ),
    );
  }

  // --- Widget Carte Info ---
  Widget _buildInfoCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(2, 2)),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 26),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          Text(title, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        ],
      ),
    );
  }
}
