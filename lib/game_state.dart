// game_state.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'player_data.dart';
import 'obs_websocket_service.dart';

class GameState extends ChangeNotifier {
  List<PlayerData> _allPlayers = []; 
  int activePlayerCount = 2; 
  int startingLife = 40;
  int monarchIndex = -1; // <-- NUEVO: -1 significa que nadie es monarca aún
  
  int obsPort = 8080;
  List<String> get obsUrls => _obsService.localIps;

  final ObsWebSocketService _obsService = ObsWebSocketService(); 

  final List<Color> _defaultColors = [
    Colors.amber[400]!, Colors.red[600]!, Colors.blue[700]!,
    Colors.green[600]!, Colors.purple[600]!, Colors.teal[600]!,
  ];

  GameState({int initialPlayers = 2}) {
    activePlayerCount = initialPlayers;
    _initPlayers();
    _initGame(); 
  }

  Future<void> _initGame() async {
    await _loadGame();
    _obsService.startServer(this, obsPort); 
  }

  void _initPlayers() {
    _allPlayers = List.generate(
      6,
      (index) => PlayerData(
        name: 'Jugador ${index + 1}',
        color: _defaultColors[index % _defaultColors.length],
        life: startingLife,
      ),
    );
  }

  List<PlayerData> get players => _allPlayers.sublist(0, activePlayerCount);

  Future<void> _saveGame() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setInt('activePlayerCount', activePlayerCount);
    prefs.setInt('startingLife', startingLife);
    prefs.setInt('obsPort', obsPort);
    prefs.setInt('monarchIndex', monarchIndex); // Guardamos al monarca
    List<String> playersJson = _allPlayers.map((p) => jsonEncode(p.toJson())).toList();
    prefs.setStringList('players', playersJson);
  }

  Future<void> _loadGame() async {
    final prefs = await SharedPreferences.getInstance();
    List<String>? playersJson = prefs.getStringList('players');
    
    obsPort = prefs.getInt('obsPort') ?? 8080;
    monarchIndex = prefs.getInt('monarchIndex') ?? -1;

    if (playersJson != null && playersJson.isNotEmpty) {
      activePlayerCount = prefs.getInt('activePlayerCount') ?? 2;
      startingLife = prefs.getInt('startingLife') ?? 40;
      List<PlayerData> loadedPlayers = playersJson.map((p) => PlayerData.fromJson(jsonDecode(p))).toList();
      for (int i = 0; i < loadedPlayers.length && i < 6; i++) {
        _allPlayers[i] = loadedPlayers[i];
      }
    }
    notifyListeners(); 
  }

  void applySettings(int playerCount, int life, int newPort) {
    startingLife = life;
    activePlayerCount = playerCount; 
    if (obsPort != newPort) {
      obsPort = newPort;
      _obsService.startServer(this, obsPort);
    }
    resetAll();
    _saveGame(); 
  }

  // <-- NUEVO: LÓGICA DEL MONARCA -->
  void setMonarch(int index) {
    monarchIndex = index;
    _saveGame();
    notifyListeners();
  }

  // <-- NUEVO: LÓGICA DE DAÑO DE COMANDANTE ESPECÍFICO -->
  void updateSpecificCommanderDamage(int targetPlayerIndex, int opponentIndex, int delta) {
    String key = opponentIndex.toString();
    int current = _allPlayers[targetPlayerIndex].commanderDamages[key] ?? 0;
    current += delta;
    if (current < 0) current = 0;
    _allPlayers[targetPlayerIndex].commanderDamages[key] = current;
    _saveGame();
    notifyListeners();
  }

  void updatePlayerName(int index, String newName) {
    _allPlayers[index].name = newName;
    _saveGame(); notifyListeners();
  }

  void updatePlayerColor(int index, Color newColor) {
    _allPlayers[index].color = newColor;
    _allPlayers[index].imagePath = null; 
    _saveGame(); notifyListeners();
  }

  void updatePlayerImage(int index, String imagePath) {
    _allPlayers[index].imagePath = imagePath;
    _saveGame(); notifyListeners();
  }

  // <-- NUEVO: Función para rendirse o revivir
  void togglePlayerDeath(int index) {
    _allPlayers[index].isDead = !_allPlayers[index].isDead;
    _saveGame();
    notifyListeners();
  }

  // Modificado: Ahora permite que la vida baje de 0
  void updateLife(int index, int delta) {
    _allPlayers[index].life += delta;
    // ELIMINAMOS la restricción de "if (life < 0) life = 0"
    // Ahora pueden tener vida negativa por efectos de cartas especiales.
    _saveGame(); 
    notifyListeners();
  }
  
  void resetAll() {
    monarchIndex = -1; // Se resetea el monarca
    for (var player in _allPlayers) { player.reset(startingLife); }
    _saveGame(); notifyListeners();
  }
  
  void updatePoison(int index, int delta) {
    _allPlayers[index].poison += delta;
    if (_allPlayers[index].poison < 0) _allPlayers[index].poison = 0;
    _saveGame(); notifyListeners();
  }

  void updateCommanderCast(int index, int delta) {
    _allPlayers[index].commanderCast += delta;
    if (_allPlayers[index].commanderCast < 0) _allPlayers[index].commanderCast = 0;
    _saveGame(); notifyListeners();
  }

  @override
  void notifyListeners() {
    super.notifyListeners(); 
    _obsService.scheduleBroadcast(); 
  }
}