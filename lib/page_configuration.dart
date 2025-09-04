// ConfigurationPage - version mise à jour selon tes dernières demandes
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'page_accueil.dart';

class ConfigurationPage extends StatefulWidget {
  const ConfigurationPage({super.key});

  @override
  State<ConfigurationPage> createState() => _ConfigPageState();
}

class _ConfigPageState extends State<ConfigurationPage>
    with SingleTickerProviderStateMixin {
  final supabase = Supabase.instance.client;

  // Valeurs (conservent la logique, même si on n'affiche plus actuel/optimal)
  int? seuilHumidite;
  int? seuilOptimal;
  final TextEditingController _controller = TextEditingController();
  bool isLocked = false;
  String message = "";

  // Plant selection
  String? selectedPlantKey; // 'cereales' ou 'fruits'
  final Map<String, Map<String, dynamic>> plantTypes = {
    'cereales': {
      'title': 'Céréales & Oléagineux',
      'asset': 'assets/cereales_oleagineux.jpg',
      'min': 10,
      'max': 20,
    },
    'fruits': {
      'title': 'Fruits & Légumes',
      'asset': 'assets/fruits_legumes.jpg',
      'min': 80,
      'max': 95,
    },
  };

  Timer? _unlockTimer; // timer pour unlock 5min
  int remainingSeconds = 0; // affichage compteur

  // Heure & température
  String heureActuelle = DateFormat('HH:mm').format(DateTime.now());
  int temperature = 0;
  Timer? _tempPeriodicTimer;

  // Animations
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;

  // bouton scale press state
  bool _isButtonPressed = false;

  @override
  void initState() {
    super.initState();
    fetchConfiguration();
    fetchTemperature();

    // refresh température toutes les X secondes (ici 30s)
    _tempPeriodicTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      fetchTemperature();
    });

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(_animController);

    // Mettre à jour l’heure chaque minute
    Timer.periodic(const Duration(minutes: 1), (timer) {
      setState(() {
        heureActuelle = DateFormat('HH:mm').format(DateTime.now());
      });
    });

    // Listener pour activer/désactiver le bouton
    _controller.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _unlockTimer?.cancel();
    _tempPeriodicTimer?.cancel();
    _animController.dispose();
    _controller.dispose();
    super.dispose();
  }

  // ----------- Fetch initial configuration -------------
  Future<void> fetchConfiguration() async {
    try {
      final response = await supabase.from('configuration').select().limit(1);
      if (response.isNotEmpty) {
        final data = response[0];
        setState(() {
          seuilHumidite = data['seuil_humidite'] != null
              ? data['seuil_humidite'] as int
              : null;
          final plant = data['plant_type'] as String?;
          if (plant != null && plantTypes.containsKey(plant)) {
            selectedPlantKey = plant;
            final min = plantTypes[plant]!['min'] as int;
            final max = plantTypes[plant]!['max'] as int;
            seuilOptimal = ((min + max) / 2).round();
          }
          if (seuilHumidite != null) {
            _startLockCountdown(const Duration(minutes: 5));
            message =
                "⚡ Le seuil est déjà enregistré, attends 5 min pour définir un nouveau seuil.";
            _controller.text = seuilHumidite.toString();
          }
        });
      }
    } catch (e) {
      setState(() {
        message = "Erreur lors de la récupération de la configuration.";
      });
      _showTemporaryMessage(message);
    }
  }

  // ----------- Fetch temperature -------------
  Future<void> fetchTemperature() async {
    try {
      final response = await supabase.from('capteurs').select().limit(1);
      if (response.isNotEmpty) {
        final data = response[0];
        setState(() {
          temperature = (data['temperature'] ?? 0) as int;
        });
      }
    } catch (e) {
      // silent
    }
  }

  // ----------- Lock countdown helper -------------
  void _startLockCountdown(Duration duration) {
    _unlockTimer?.cancel();
    remainingSeconds = duration.inSeconds;
    setState(() {
      isLocked = true;
    });

    _unlockTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (remainingSeconds <= 0) {
        t.cancel();
        setState(() {
          isLocked = false;
          remainingSeconds = 0;
          message = "";
        });
      } else {
        setState(() {
          remainingSeconds -= 1;
        });
      }
    });
  }

  String _formatRemaining(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return "$m:$s";
  }

  // ----------- Message animé -------------
  void _showTemporaryMessage(String text, {int seconds = 4}) {
    setState(() => message = text);
    _animController.forward(from: 0);
    // auto hide
    Timer(Duration(seconds: seconds), () {
      setState(() {
        message = "";
      });
    });
  }

  // ----------- Save configuration (avec confirmation) -------------
  Future<void> saveConfiguration() async {
    if (selectedPlantKey == null) {
      _showTemporaryMessage(
        "⚠️ Choisis d'abord le type de plante avant de définir un seuil.",
      );
      return;
    }
    if (_controller.text.isEmpty) {
      _showTemporaryMessage("⚠️ Entre un seuil valide.");
      return;
    }

    final entered = int.tryParse(_controller.text);
    if (entered == null) {
      _showTemporaryMessage("⚠️ Le seuil doit être un nombre entier.");
      return;
    }

    final min = plantTypes[selectedPlantKey]!['min'] as int;
    final max = plantTypes[selectedPlantKey]!['max'] as int;

    if (entered < min || entered > max) {
      _showTemporaryMessage(
        "Désolé ! Ce seuil n'existe pas pour ce type de plante. "
        "Pour ${plantTypes[selectedPlantKey]!['title']}, choix entre $min% a $max%.",
      );
      return;
    }

    // modal confirmation
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Confirmer l'enregistrement"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("Type: ${plantTypes[selectedPlantKey]!['title']}"),
            const SizedBox(height: 8),
            Text("Seuil à enregistrer: $entered%"),
            const SizedBox(height: 8),
            Text("Ce seuil activera l'irrigation automatiquement."),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Annuler"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Confirmer"),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    // upsert dans Supabase
    try {
      final midpoint = ((min + max) / 2).round();

      await supabase.from('configuration').upsert({
        'id': 1,
        'seuil_humidite': entered,
        'seuil_optimal': midpoint,
        'plant_type': selectedPlantKey,
      });

      setState(() {
        seuilHumidite = entered;
        seuilOptimal = midpoint;
      });

      _startLockCountdown(const Duration(minutes: 5));

      _showTemporaryMessage(
        "✅ Seuil défini à $entered%. Enregistré avec succès.",
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Seuil enregistré avec succès !"),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      _showTemporaryMessage(
        "Erreur lors de l'enregistrement. Vérifie ta connexion.",
      );
    }
  }

  // ----------- Lorsque l'utilisateur choisit un type de plante -------------
  void _onSelectPlant(String key) {
    setState(() {
      selectedPlantKey = key;
      // effacer seuil actuel & optimal (comme demandé) et champ texte
      seuilHumidite = null;
      seuilOptimal = null;
      _controller.text = "";
      // définir la valeur recommandée (midpoint) pour logique interne
      final min = plantTypes[key]!['min'] as int;
      final max = plantTypes[key]!['max'] as int;
      seuilOptimal = ((min + max) / 2).round();
    });

    _showTemporaryMessage(
      "${plantTypes[key]!['title']} sélectionné. "
      "Plage recommandée: ${plantTypes[key]!['min']}% à ${plantTypes[key]!['max']}%.",
    );
  }

  // ----------- UI -------------
  @override
  Widget build(BuildContext context) {
    final headerHeight = 100.0; // réduit légèrement comme demandé
    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey[100],
        body: RefreshIndicator(
          onRefresh: () async {
            await fetchTemperature();
            await fetchConfiguration();
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 14.0,
                vertical: 12,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // En-tete réduite, coins moins arrondis
                  Container(
                    height: headerHeight,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 36,
                    ),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.green.shade800,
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
                              MaterialPageRoute(
                                builder: (_) => const AccueilPage(),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 6),
                        // icône configuration (FontAwesome)
                        const FaIcon(
                          FontAwesomeIcons.gear,
                          color: Colors.white,
                          size: 26,
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          "CONFIGURATION",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                          ),
                        ),
                        const Spacer(),
                        if (isLocked)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white24,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.lock,
                                  color: Colors.white,
                                  size: 16,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  "Verrouillé ${remainingSeconds > 0 ? '(${_formatRemaining(remainingSeconds)})' : ''}",
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Heure & temp (sans les libellés, plus grandes)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      children: [
                        Text(
                          heureActuelle,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          "$temperature°C",
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: Colors.orangeAccent,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 22),

                  // Bloc sélection type de plante (cartes) - images doivent être présentes
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      children: plantTypes.keys.map((key) {
                        final p = plantTypes[key]!;
                        final selected = selectedPlantKey == key;
                        return Expanded(
                          child: GestureDetector(
                            onTap: isLocked ? null : () => _onSelectPlant(key),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              margin: const EdgeInsets.symmetric(horizontal: 6),
                              padding: const EdgeInsets.symmetric(
                                vertical: 12,
                                horizontal: 10,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? Colors.green.shade50
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black12,
                                    blurRadius: selected ? 12 : 6,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                                border: Border.all(
                                  color: selected
                                      ? Colors.green.shade700
                                      : Colors.transparent,
                                  width: selected ? 1.6 : 0,
                                ),
                              ),
                              child: Column(
                                children: [
                                  // image du type (assure-toi que assets existent)
                                  SizedBox(
                                    height: 68,
                                    child: Image.asset(
                                      p['asset'] as String,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    p['title'] as String,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: selected
                                          ? Colors.green.shade800
                                          : Colors.black87,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    "${p['min']}% a ${p['max']}%",
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                  const SizedBox(height: 22),

                  // Bloc seuil + instructions (carte moderne) - icône goutte (FaIcon)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Card(
                      elevation: 6,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                const FaIcon(
                                  FontAwesomeIcons.tint,
                                  color: Colors.teal,
                                  size: 28,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: TextField(
                                    controller: _controller,
                                    keyboardType: TextInputType.number,
                                    enabled: !isLocked,
                                    decoration: InputDecoration(
                                      labelText:
                                          "Définir ton seuil d'humidité du sol (%)",
                                      border: const OutlineInputBorder(),
                                      suffixIcon: isLocked
                                          ? const Icon(
                                              Icons.lock,
                                              color: Colors.grey,
                                            )
                                          : null,
                                    ),
                                    // Le clavier numérique reste activé. Pas de boutons +/-
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                selectedPlantKey == null
                                    ? "Choisis d'abord un type de plante, puis définis ton seuil."
                                    : "Définis ton seuil pour ${plantTypes[selectedPlantKey]!['title']}.",
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                            // NOTE: On n'affiche plus "Seuil actuel" ni "Seuil optimal" comme demandé.
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Message animé (si présent)
                  if (message.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: FadeTransition(
                        opacity: _fadeAnimation,
                        child: Card(
                          color: Colors.green.shade50,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 3,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                const Icon(Icons.info, color: Colors.green),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    message,
                                    style: const TextStyle(fontSize: 15),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                  const SizedBox(height: 18),

                  // Bouton ENREGISTRER avec effet scale et boxShadow dynamique
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 72),
                    child: GestureDetector(
                      onTapDown: (_) => setState(() => _isButtonPressed = true),
                      onTapUp: (_) => setState(() => _isButtonPressed = false),
                      onTapCancel: () =>
                          setState(() => _isButtonPressed = false),
                      child: AnimatedScale(
                        scale: _isButtonPressed ? 0.97 : 1.0,
                        duration: const Duration(milliseconds: 120),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          decoration: BoxDecoration(
                            boxShadow: _controller.text.isNotEmpty && !isLocked
                                ? [
                                    BoxShadow(
                                      color: Colors.green.shade300.withOpacity(
                                        0.45,
                                      ),
                                      blurRadius: 14,
                                      offset: const Offset(0, 6),
                                    ),
                                  ]
                                : [],
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: ElevatedButton(
                            onPressed: (isLocked || _controller.text.isEmpty)
                                ? null
                                : saveConfiguration,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isLocked
                                  ? Colors.grey
                                  : Colors.green.shade700,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                            child: const Center(
                              child: Text(
                                "ENREGISTRER",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
