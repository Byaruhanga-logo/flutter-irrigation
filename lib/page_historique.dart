import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'page_accueil.dart';

class HistoriquePage extends StatefulWidget {
  const HistoriquePage({super.key});

  @override
  State<HistoriquePage> createState() => _HistoriquePageState();
}

class _HistoriquePageState extends State<HistoriquePage>
    with SingleTickerProviderStateMixin {
  final supabase = Supabase.instance.client;
  String searchQuery = "";
  String selectedFilter = "Aujourd'hui";

  late final AnimationController _animationController;
  late final Animation<double> _animation;

  String _temperature = "--°C";

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _animation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );

    _fetchTemperature();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  /// 🔹 Récupération température depuis Supabase
  Future<void> _fetchTemperature() async {
    try {
      final res = await supabase
          .from("capteurs")
          .select()
          .order("id", ascending: false)
          .limit(1);

      if (res.isNotEmpty) {
        setState(() {
          _temperature = "${res[0]['temperature']}°C";
        });
      }
    } catch (e) {
      debugPrint("Erreur récupération température : $e");
    }
  }

  Future<List<Map<String, dynamic>>> fetchHistorique() async {
    final response = await supabase
        .from('donnees_irrigation')
        .select()
        .order('dernier_arrosage', ascending: false);

    return List<Map<String, dynamic>>.from(response);
  }

  /// 🔹 Application des filtres + recherche avancée
  List<Map<String, dynamic>> applyFilters(List<Map<String, dynamic>> data) {
    DateTime now = DateTime.now();
    return data.where((entry) {
      final dateStr = entry['dernier_arrosage'];
      if (dateStr == null) return false;
      DateTime date = DateTime.tryParse(dateStr) ?? now;

      // 🔍 Recherche avancée
      if (searchQuery.isNotEmpty) {
        final query = searchQuery.toLowerCase();
        if (!(dateStr.toLowerCase().contains(query) ||
            (entry['etat'] ?? "").toString().toLowerCase().contains(query) ||
            (entry['humidite'] ?? "").toString().toLowerCase().contains(
              query,
            ))) {
          return false;
        }
      }

      // Filtres
      if (selectedFilter == "Aujourd'hui") {
        return date.year == now.year &&
            date.month == now.month &&
            date.day == now.day;
      } else if (selectedFilter == "Cette semaine") {
        DateTime startOfWeek = now.subtract(Duration(days: now.weekday - 1));
        return date.isAfter(startOfWeek) &&
            date.isBefore(now.add(const Duration(days: 1)));
      } else if (selectedFilter == "Ce mois") {
        return date.year == now.year && date.month == now.month;
      }
      return true;
    }).toList();
  }

  Widget buildFilterTabs() {
    final filters = ["Aujourd'hui", "Cette semaine", "Ce mois"];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: filters.map((filter) {
        final bool isActive = filter == selectedFilter;
        return GestureDetector(
          onTap: () => setState(() => selectedFilter = filter),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: isActive ? Colors.green.shade800 : Colors.grey.shade200,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              filter,
              style: TextStyle(
                color: isActive ? Colors.white : Colors.black87,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final heureActuelle = DateFormat("HH:mm").format(now);

    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey[100],
        body: Column(
          children: [
            // 🔹 En-tête (vert foncé, coins arrondis seulement en bas)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
              decoration: BoxDecoration(
                color: Colors.green.shade800,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(23),
                  bottomRight: Radius.circular(23),
                ),
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back,
                      color: Colors.white,
                      size: 26,
                    ),
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const AccueilPage()),
                      );
                    },
                  ),
                  const SizedBox(width: 10),
                  const Icon(
                    FontAwesomeIcons.clockRotateLeft,
                    color: Colors.white,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    "HISTORIQUE",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.refresh, color: Colors.white),
                    onPressed: () async {
                      await _fetchTemperature();
                      setState(() {});
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 🔹 Heure + Température (taille réduite)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    heureActuelle,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    _temperature,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.orange,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 🔹 Filtres juste sous heure/température
            buildFilterTabs(),
            const SizedBox(height: 12),

            // 🔹 Barre de recherche
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                decoration: InputDecoration(
                  hintText: "🔍 Rechercher (date, humidité, état)...",
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (val) => setState(() => searchQuery = val),
              ),
            ),

            const SizedBox(height: 16),

            // 🔹 Liste Historique avec RefreshIndicator
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  await _fetchTemperature();
                  setState(() {});
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: FutureBuilder<List<Map<String, dynamic>>>(
                    future: fetchHistorique(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(color: Colors.green),
                        );
                      } else if (snapshot.hasError) {
                        return Center(
                          child: Text(
                            "Erreur: ${snapshot.error}",
                            style: const TextStyle(
                              fontSize: 16,
                              color: Colors.red,
                            ),
                          ),
                        );
                      }

                      final data = snapshot.data ?? [];
                      final filteredData = applyFilters(data);

                      if (filteredData.isEmpty) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 20),
                            child: Text(
                              "📭 Pas encore de données pour cette période.\nToutes vos données historiques s’afficheront ici.",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey,
                              ),
                            ),
                          ),
                        );
                      }

                      _animationController.forward();

                      return ListView.builder(
                        itemCount: filteredData.length,
                        itemBuilder: (context, index) {
                          final entry = filteredData[index];
                          final etat = (entry['etat'] ?? "OFF").toString();
                          final humidite = entry['humidite'] ?? 0;
                          final dateStr = entry['dernier_arrosage'] ?? "-";

                          String formattedDate = "-";
                          try {
                            final parsedDate = DateTime.parse(dateStr);
                            formattedDate = DateFormat(
                              'dd/MM/yyyy HH:mm',
                            ).format(parsedDate);
                          } catch (_) {}

                          return FadeTransition(
                            opacity: _animation,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0, 0.2),
                                end: Offset.zero,
                              ).animate(_animation),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: etat == "ON"
                                      ? Colors.green
                                      : Colors.red,
                                  child: Icon(
                                    etat == "ON" ? Icons.check : Icons.close,
                                    color: Colors.white,
                                  ),
                                ),
                                title: Text("Humidité : $humidite%"),
                                subtitle: Text("Arrosage : $formattedDate"),
                                trailing: Text(
                                  etat == "ON"
                                      ? "Pompe active"
                                      : "Pompe arrêtée",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: etat == "ON"
                                        ? Colors.green
                                        : Colors.red,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 🔹 Widget grille modernisée avec animation
  Widget buildAnimatedCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: ScaleTransition(
        scale: _animation,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 6,
                offset: Offset(2, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FaIcon(icon, color: color, size: 28),
              const SizedBox(height: 8),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                title,
                style: const TextStyle(fontSize: 13, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
