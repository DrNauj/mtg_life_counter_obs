// main.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart'; // <-- Para el tutorial
import 'package:wakelock_plus/wakelock_plus.dart'; // <-- Para la pantalla encendida

import 'game_state.dart';
import 'player_zone.dart';
import 'dice_overlay.dart';

// flutter clean
// flutter pub get
// flutter build apk --release

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  
  // ¡MAGIA! Esto mantiene la pantalla encendida permanentemente
  WakelockPlus.enable(); 

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]).then((_) {
    runApp(MyApp());
  });
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => GameState(initialPlayers: 2),
      child: MaterialApp(
        title: 'MTG Life Counter',
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark().copyWith(
          scaffoldBackgroundColor: Colors.black, 
        ),
        home: LifeCounterPage(), // <-- Ahora esto llama a un StatefulWidget
      ),
    );
  }
}

// Convertimos LifeCounterPage a StatefulWidget para poder mostrar el pop-up al inicio
class LifeCounterPage extends StatefulWidget {
  @override
  _LifeCounterPageState createState() => _LifeCounterPageState();
}

class _LifeCounterPageState extends State<LifeCounterPage> {
  
  @override
  void initState() {
    super.initState();
    _checkFirstTime(); // Revisamos si es la primera vez al abrir la app
  }

  // Lógica para mostrar el tutorial solo una vez
  Future<void> _checkFirstTime() async {
    final prefs = await SharedPreferences.getInstance();
    bool hasSeenTutorial = prefs.getBool('hasSeenTutorial') ?? false;

    if (!hasSeenTutorial) {
      // addPostFrameCallback espera a que la pantalla se dibuje por completo para soltar el popup
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showWelcomeDialog();
      });
      // Marcamos que ya lo vio para que no vuelva a salir
      await prefs.setBool('hasSeenTutorial', true);
    }
  }

  void _showWelcomeDialog() {
    showDialog(
      context: context,
      barrierDismissible: false, // Obliga al usuario a darle al botón de "¡Entendido!"
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              Icon(Icons.auto_awesome, color: Colors.amber),
              SizedBox(width: 10),
              Expanded(child: Text("¡Bienvenido!", style: TextStyle(fontWeight: FontWeight.bold))),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Aquí tienes una guía rápida para gobernar la mesa:", style: TextStyle(color: Colors.white70)),
                SizedBox(height: 15),
                _buildTutorialBullet(Icons.swipe_vertical, "Vidas y Contadores:", "Desliza el dedo hacia arriba o abajo sobre los números para sumar o restar rápidamente."),
                _buildTutorialBullet(Icons.brush, "Personalización:", "Toca el nombre del jugador para cambiar su nombre, elegir un color o subir la foto de su Comandante."),
                _buildTutorialBullet(Icons.casino, "Lanzar Dados:", "Toca el dado en el centro de la pantalla para decidir quién empieza la partida."),
                _buildTutorialBullet(Icons.connected_tv, "Modo Streamer (OBS):", "En la tuerca de ajustes (⚙️) encontrarás un enlace especial para enviar esta pantalla a tu transmisión en vivo por Wi-Fi."),
              ],
            ),
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              onPressed: () => Navigator.pop(context),
              child: Text("¡A Jugar!", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  // Un pequeño widget para que los puntos del tutorial se vean bonitos
  Widget _buildTutorialBullet(IconData icon, String title, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.amber, size: 24),
          SizedBox(width: 10),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: TextStyle(fontSize: 14, color: Colors.white),
                children: [
                  TextSpan(text: "$title ", style: TextStyle(fontWeight: FontWeight.bold)),
                  TextSpan(text: text, style: TextStyle(color: Colors.white70)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // EL RESTO DEL CÓDIGO SE MANTIENE EXACTAMENTE IGUAL QUE ANTES
  // Solo asegúrate de agregar el widget. delante de gameState si lo necesitas
  // =========================================================================

  @override
  Widget build(BuildContext context) {
    final gameState = Provider.of<GameState>(context);
    int playerCount = gameState.players.length;

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            _buildTableLayout(playerCount),
            Center(
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.85), 
                  borderRadius: BorderRadius.circular(30), 
                  border: Border.all(color: Colors.white30, width: 2), 
                  boxShadow: [
                    BoxShadow(color: Colors.black54, blurRadius: 10, spreadRadius: 2)
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min, 
                  children: [
                    IconButton(
                      icon: Icon(Icons.casino, color: Colors.white, size: 28),
                      onPressed: () {
                        showDialog(
                          context: context, 
                          barrierColor: Colors.black87,
                          builder: (context) => DiceOverlay(playerCount: playerCount),
                        );
                      },
                    ),
                    Container(width: 2, height: 24, color: Colors.white24, margin: EdgeInsets.symmetric(horizontal: 4)),
                    Container(width: 63, height: 24, margin: EdgeInsets.symmetric(horizontal: 4)),
                    Container(width: 2, height: 24, color: Colors.white24, margin: EdgeInsets.symmetric(horizontal: 4)),
                    IconButton(
                      icon: Icon(Icons.settings, color: Colors.white, size: 28),
                      onPressed: () {
                        _showSettingsDialog(context, gameState);
                      },
                    ),
                    Container(width: 2, height: 24, color: Colors.white24, margin: EdgeInsets.symmetric(horizontal: 4)),
                    Container(width: 63, height: 24, margin: EdgeInsets.symmetric(horizontal: 4)),
                    Container(width: 2, height: 24, color: Colors.white24, margin: EdgeInsets.symmetric(horizontal: 4)),
                    IconButton(
                      icon: Icon(Icons.refresh, color: Colors.redAccent, size: 28),
                      onPressed: () {
                        _showResetConfirmation(context, gameState);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showResetConfirmation(BuildContext context, GameState gameState) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text("¿Reiniciar Partida?"),
          content: Text("Las vidas y contadores volverán a su valor inicial. Los nombres y colores se mantendrán."),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text("Cancelar", style: TextStyle(color: Colors.white70)),
            ),
            TextButton(
              onPressed: () {
                gameState.resetAll(); 
                Navigator.pop(context);
              },
              child: Text("Sí, reiniciar", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  void _showSettingsDialog(BuildContext context, GameState gameState) {
    int tempPlayers = gameState.activePlayerCount;
    int tempLife = gameState.startingLife;
    int tempPort = gameState.obsPort; 
    TextEditingController portController = TextEditingController(text: tempPort.toString());
    
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text("Ajustes de Partida"),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text("Jugadores: $tempPlayers", style: TextStyle(fontSize: 16)),
                    Slider(
                      value: tempPlayers.toDouble(),
                      min: 2, max: 4, divisions: 2,
                      label: tempPlayers.toString(),
                      onChanged: (val) => setState(() => tempPlayers = val.toInt()),
                    ),
                    Divider(height: 30, color: Colors.white24),

                    Text("Vida Inicial: $tempLife", style: TextStyle(fontSize: 16)),
                    SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [20, 30, 40].map((life) {
                        return ChoiceChip(
                          label: Text(life.toString()),
                          selected: tempLife == life,
                          onSelected: (selected) {
                            if (selected) setState(() => tempLife = life);
                          },
                        );
                      }).toList(),
                    ),
                    Divider(height: 30, color: Colors.white24),

                    Text("Conexión con OBS", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.amber)),
                    SizedBox(height: 10),

                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.black26, 
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.white10)
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("1. Añade una fuente de 'Navegador' en OBS.", style: TextStyle(fontSize: 13, color: Colors.white70)),
                          SizedBox(height: 4),
                          Text("2. Copia este enlace exacto:", style: TextStyle(fontSize: 13, color: Colors.white70)),
                          SizedBox(height: 8),
                          
                          if (gameState.obsUrls.isNotEmpty)
                            ...gameState.obsUrls.map((url) => Padding(
                                  padding: const EdgeInsets.only(bottom: 4.0),
                                  child: SelectableText("$url/$tempPlayers", 
                                    style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 16)
                                  ),
                                )).toList()
                          else
                            Text("Esperando conexión Wi-Fi...", style: TextStyle(color: Colors.redAccent)),
                        ],
                      ),
                    ),
                    
                    SizedBox(height: 15),
                    TextField(
                      controller: portController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: "Puerto del Servidor",
                        prefixIcon: Icon(Icons.router),
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onChanged: (val) {
                        tempPort = int.tryParse(val) ?? 8080;
                      },
                    ),

                    SizedBox(height: 20),
                    // --- NUEVO: BOTÓN DE VER TUTORIAL ---
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        icon: Icon(Icons.help_outline, color: Colors.amber),
                        label: Text("Ver Tutorial de Ayuda", style: TextStyle(color: Colors.white)),
                        onPressed: () {
                          Navigator.pop(context); // Cierra los ajustes
                          _showWelcomeDialog(); // Abre el tutorial (función que ya tienes arriba en main.dart)
                        },
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text("Cancelar", style: TextStyle(color: Colors.red)),
                ),
                TextButton(
                  onPressed: () {
                    gameState.applySettings(tempPlayers, tempLife, tempPort);
                    Navigator.pop(context);
                  },
                  child: Text("Aplicar y Reiniciar", style: TextStyle(color: Colors.green)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildTableLayout(int count) {
    const double centerGap = 80.0; 

    if (count == 2) {
      return Column(
        children: [
          Expanded(child: RotatedBox(quarterTurns: 2, child: PlayerZone(index: 1, isWideLayout: true))),
          SizedBox(height: centerGap), 
          Expanded(child: RotatedBox(quarterTurns: 0, child: PlayerZone(index: 0, isWideLayout: true))),
        ],
      );
    } else if (count == 3) {
      return Column(
        children: [
          Expanded(
            child: Row(
              children: [
                Expanded(child: RotatedBox(quarterTurns: 1, child: PlayerZone(index: 1, isWideLayout: false))),
                Expanded(child: RotatedBox(quarterTurns: 3, child: PlayerZone(index: 2, isWideLayout: false))),
              ],
            ),
          ),
          SizedBox(height: centerGap), 
          Expanded(child: RotatedBox(quarterTurns: 0, child: PlayerZone(index: 0, isWideLayout: true))),
        ],
      );
    } else if (count == 4) {
      return Column(
        children: [
          Expanded(
            child: Row(
              children: [
                Expanded(child: RotatedBox(quarterTurns: 1, child: PlayerZone(index: 1, isWideLayout: false))),
                Expanded(child: RotatedBox(quarterTurns: 3, child: PlayerZone(index: 2, isWideLayout: false))),
              ],
            ),
          ),
          SizedBox(height: centerGap),
          Expanded(
            child: Row(
              children: [
                Expanded(child: RotatedBox(quarterTurns: 1, child: PlayerZone(index: 0, isWideLayout: false))),
                Expanded(child: RotatedBox(quarterTurns: 3, child: PlayerZone(index: 3, isWideLayout: false))),
              ],
            ),
          ),
        ],
      );
    }
    return Center(child: Text("Soporte para $count jugadores en construcción"));
  }
}