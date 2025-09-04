import 'dart:async';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'page_accueil.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage>
    with SingleTickerProviderStateMixin {
  final supabase = Supabase.instance.client;

  late final AnimationController _animationController;
  late final TextEditingController _searchController;

  String selectedFilter = "infos"; // alertes, infos, erreurs
  String _temperature = "--°C";
  String _heure = "--:--";

  Timer? _timer;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();

    _searchController = TextEditingController();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _fetchTemperature();
    _fetchHeure();

    // 🔹 Mise à jour heure en temps réel
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      _fetchHeure();
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _timer?.cancel();
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  /// 🔹 Récupérer température depuis Supabase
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

  /// 🔹 Récupérer heure actuelle
  void _fetchHeure() {
    final now = DateTime.now();
    setState(() {
      _heure = DateFormat("HH:mm").format(now);
    });
  }

  Future<List<Map<String, dynamic>>> fetchNotifications() async {
    final response = await supabase
        .from('notifications')
        .select()
        .order('created_at', ascending: false);

    List<Map<String, dynamic>> allNotifs = List<Map<String, dynamic>>.from(
      response,
    );

    allNotifs = allNotifs.where((notif) {
      final type = (notif['type'] ?? "infos").toLowerCase();
      return type == selectedFilter;
    }).toList();

    final query = _searchController.text.trim().toLowerCase();
    if (query.isNotEmpty) {
      allNotifs = allNotifs
          .where(
            (notif) =>
                (notif['titre'] ?? "").toLowerCase().contains(query) ||
                (notif['description'] ?? "").toLowerCase().contains(query),
          )
          .toList();
    }

    return allNotifs;
  }

  Color getIndicatorColor(String type) {
    switch (type.toLowerCase()) {
      case "alertes":
        return Colors.red;
      case "erreurs":
        return Colors.orange;
      default:
        return Colors.green;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey[100],
        body: Column(
          children: [
            // 🔹 En-tête verte foncée, plus grande, moins arrondie
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Color(0xFF1B5E20), // Vert foncé
                borderRadius: BorderRadius.only(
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
                  const SizedBox(width: 8),
                  const FaIcon(
                    FontAwesomeIcons.bell,
                    color: Colors.white,
                    size: 24,
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    "NOTIFICATIONS",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // 🔹 Heure + Température (plus petites et compactes)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _heure,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  Text(
                    _temperature,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.orangeAccent,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // 🔹 Filtres (compact)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  filterButton("Mes alertes", "alertes"),
                  filterButton("Mes infos", "infos"),
                  filterButton("Les erreurs", "erreurs"),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // 🔹 Barre de recherche
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: "🔍 Rechercher une notification...",
                  prefixIcon: const Icon(Icons.search, color: Colors.green),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 16,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (value) {
                  if (_debounce?.isActive ?? false) _debounce!.cancel();
                  _debounce = Timer(
                    const Duration(milliseconds: 400),
                    () => setState(() {}),
                  );
                },
              ),
            ),

            const SizedBox(height: 16),

            // 🔹 Liste notifications avec RefreshIndicator
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: RefreshIndicator(
                  onRefresh: () async {
                    await _fetchTemperature();
                    setState(() {});
                  },
                  child: FutureBuilder<List<Map<String, dynamic>>>(
                    future: fetchNotifications(),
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
                              color: Colors.red,
                              fontSize: 16,
                            ),
                          ),
                        );
                      }

                      final notifications = snapshot.data ?? [];

                      if (notifications.isEmpty) {
                        return const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              FaIcon(
                                FontAwesomeIcons.bellSlash,
                                size: 48,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 12),
                              Text(
                                "Aucune notification pour le moment.\nVos alertes s’afficheront ici.",
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      _animationController.forward(from: 0);

                      return ListView.builder(
                        itemCount: notifications.length,
                        itemBuilder: (context, index) {
                          final notif = notifications[index];
                          final title = notif['titre'] ?? "Notification";
                          final description = notif['description'] ?? "";
                          final dateStr = notif['date'] ?? "-";
                          final type = notif['type'] ?? "infos";

                          String formattedDate = "-";
                          try {
                            final parsedDate = DateTime.parse(dateStr);
                            formattedDate = DateFormat(
                              'dd/MM/yyyy HH:mm',
                            ).format(parsedDate);
                          } catch (_) {}

                          final indicatorColor = getIndicatorColor(type);

                          final animation = CurvedAnimation(
                            parent: _animationController,
                            curve: Interval(
                              (index / notifications.length),
                              1.0,
                              curve: Curves.easeOut,
                            ),
                          );

                          return FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0, 0.2),
                                end: Offset.zero,
                              ).animate(animation),
                              child: Card(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                elevation: 3,
                                margin: const EdgeInsets.symmetric(vertical: 6),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.all(16),
                                  leading: CircleAvatar(
                                    radius: 24,
                                    backgroundColor: Colors.green.shade100,
                                    child: FaIcon(
                                      FontAwesomeIcons.bell,
                                      color: Colors.green.shade700,
                                    ),
                                  ),
                                  title: Text(
                                    title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const SizedBox(height: 4),
                                      Text(
                                        description,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          color: Colors.black87,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        formattedDate,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ),
                                  trailing: CircleAvatar(
                                    radius: 6,
                                    backgroundColor: indicatorColor,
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

  // 🔹 Bouton filtre capsules
  Widget filterButton(String text, String value) {
    final isSelected = selectedFilter == value;
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedFilter = value;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 8,
        ), // compact
        decoration: BoxDecoration(
          color: isSelected ? Colors.green.shade700 : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.green.shade700),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.green.shade700,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
