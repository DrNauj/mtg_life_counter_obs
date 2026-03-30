// obs_websocket_service.dart
import 'dart:io';
import 'dart:convert';
import 'dart:async'; // <-- IMPORTANTE PARA EL DELAY (DEBOUNCE)
import 'game_state.dart';

class ObsWebSocketService {
  HttpServer? _server;
  final List<WebSocket> _clients = [];
  GameState? _gameState;
  
  List<String> localIps = [];
  int currentPort = 8080;

  final Map<String, String> _imageCache = {};
  
  // NUEVO: El temporizador que evitará el lag
  Timer? _debounceTimer;

  Future<void> startServer(GameState gameState, int port) async {
    _gameState = gameState;
    currentPort = port;
    
    await stopServer();

    try {
      _server = await HttpServer.bind(InternetAddress.anyIPv4, port);
      print('🚀 SERVIDOR INICIADO EN PUERTO $port');
      
      localIps.clear();
      for (var interface in await NetworkInterface.list()) {
        for (var addr in interface.addresses) {
          if (addr.type == InternetAddressType.IPv4) {
            localIps.add('http://${addr.address}:$port');
          }
        }
      }

      _server!.listen((HttpRequest request) async {
        if (request.uri.path == '/ws' && WebSocketTransformer.isUpgradeRequest(request)) {
          WebSocket socket = await WebSocketTransformer.upgrade(request);
          _clients.add(socket);
          
          _broadcastStateActual(); // Envía inmediatamente al conectar

          socket.listen(
            (message) => _handleIncomingMessage(message),
            onDone: () => _clients.remove(socket),
            onError: (error) => _clients.remove(socket),
          );
        } else if (['/2', '/3', '/4'].contains(request.uri.path)) {
          request.response.headers.contentType = ContentType.html;
          request.response.write(_getObsHtml());
          await request.response.close();
        } else {
          request.response.statusCode = HttpStatus.notFound;
          await request.response.close();
        }
      });
    } catch (e) {
      print('❌ Error al iniciar servidor: $e');
    }
  }

  Future<void> stopServer() async {
    for (var client in _clients) { client.close(); }
    _clients.clear();
    if (_server != null) {
      await _server!.close(force: true);
      _server = null;
    }
  }

  Future<String?> _getBase64Image(String? path) async {
    if (path == null) return null;
    if (_imageCache.containsKey(path)) return _imageCache[path];

    try {
      final bytes = await File(path).readAsBytes();
      final base64String = base64Encode(bytes);
      _imageCache[path] = base64String; 
      return base64String;
    } catch (e) { return null; }
  }

  // --- NUEVO: FUNCIÓN DE DEBOUNCE QUE ELIMINA EL LAG ---
  void scheduleBroadcast() {
    // Si ya había un cronómetro contando, lo cancela
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
    
    // Inicia un nuevo cronómetro. Solo enviará datos a OBS si pasan 300ms sin que toques nada.
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      _broadcastStateActual();
    });
  }

  // La función pesada ahora solo se ejecuta cuando terminas de deslizar
  Future<void> _broadcastStateActual() async {
    if (_gameState == null || _clients.isEmpty) return;

    List<Map<String, dynamic>> playersData = [];
    for (int i = 0; i < _gameState!.players.length; i++) {
      var p = _gameState!.players[i];
      String? imageBase64 = await _getBase64Image(p.imagePath);
      playersData.add({
         'name': p.name,
         'life': p.life,
         'poison': p.poison,
         'commanderDamage': p.highestCommanderDamage,
         'commanderCast': p.commanderCast,
         'color': '#${p.color.value.toRadixString(16).substring(2, 8)}', 
         'imageBase64': imageBase64, 
         'isMonarch': _gameState!.monarchIndex == i, 
         'isDead': p.isDead, // Enviamos el estado de muerte
      });
    }

    final stateData = {
      'activePlayerCount': _gameState!.activePlayerCount,
      'startingLife': _gameState!.startingLife,
      'players': playersData,
    };

    final jsonString = jsonEncode(stateData);
    for (var client in _clients) { client.add(jsonString); }
  }

  void _handleIncomingMessage(dynamic message) {
    try {
      final data = jsonDecode(message);
      if (data['action'] == 'updateLife') {
        _gameState!.updateLife(data['playerIndex'], data['delta']);
      } else if (data['action'] == 'reset') {
        _gameState!.resetAll();
      }
    } catch (e) {}
  }
  String _getObsHtml() {
    return r'''
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>OBS MTG Overlay</title>
    <style>
        body { margin: 0; overflow: hidden; background-color: transparent; color: white; font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; }
        
        .player-container { 
            position: absolute; 
            display: flex; 
            gap: 8px; 
            padding: 10px; /* Separación de los bordes del monitor */
            opacity: 0; 
            transition: opacity 0.5s, filter 1s ease; 
        }

        /* DISEÑO EN "L" ESTRICTO HUGGING EL BORDE */
        .top-left { top: 0; left: 0; flex-direction: column; align-items: flex-start; }
        .top-left .stats { flex-direction: column; } /* Vida arriba, cerca del banner */

        .top-right { top: 0; right: 0; flex-direction: column; align-items: flex-end; }
        .top-right .stats { flex-direction: column; }

        /* SENTIDO HORARIO */
        .bottom-right { bottom: 0; right: 0; flex-direction: column-reverse; align-items: flex-end; }
        .bottom-right .stats { flex-direction: column-reverse; } /* Vida abajo, cerca del banner */

        .bottom-left { bottom: 0; left: 0; flex-direction: column-reverse; align-items: flex-start; }
        .bottom-left .stats { flex-direction: column-reverse; }
        
        /* BANNER HORIZONTAL FUSIONADO */
        .name-banner { 
            width: 320px; 
            height: 90px; 
            border-radius: 12px; 
            border: 3px solid rgba(255, 255, 255, 0.8); 
            background-size: cover; 
            background-position: center; 
            display: flex; 
            align-items: center; 
            justify-content: center; 
            box-shadow: 0 4px 10px rgba(0,0,0,0.5); 
            position: relative;
        }

        .name-text {
            font-size: 30px; font-weight: bold; text-transform: uppercase; letter-spacing: 2px; 
            text-shadow: 2px 2px 4px black, -2px -2px 4px black, 2px -2px 4px black, -2px 2px 4px black, 0px 0px 12px black;
            z-index: 2; 
        }
        
        .monarch-active { border-color: #fbbf24 !important; box-shadow: 0 0 20px #fbbf24 !important; }
        .crown-top-left { position: absolute; left: -10px; top: -10px; font-size: 40px; display: none; z-index: 5; filter: drop-shadow(2px 4px 6px black); } 
        .crown-top-right { position: absolute; right: -10px; top: -10px; font-size: 40px; display: none; z-index: 5; filter: drop-shadow(2px 4px 6px black); } 
        .crown-bottom-left { position: absolute; left: -10px; bottom: -10px; font-size: 40px; display: none; z-index: 5; filter: drop-shadow(2px 4px 6px black); }
        .crown-bottom-right { position: absolute; right: -10px; bottom: -10px; font-size: 40px; display: none; z-index: 5; filter: drop-shadow(2px 4px 6px black); }


        /* ESTADO DE DERROTA */
        .dead-state { filter: grayscale(100%) brightness(40%); }
        .skull-overlay-top { position: absolute; top: 30%; left: 50%; transform: translate(-50%, -50%); font-size: 100px; display: none; z-index: 10; filter: drop-shadow(0 0 15px red); }
        .skull-overlay-bottom { position: absolute; top: 70%; left: 50%; transform: translate(-50%, -50%); font-size: 100px; display: none; z-index: 10; filter: drop-shadow(0 0 15px red); }
        
        /* CONTADORES APILADOS EN EL BORDE */
        .stats { display: flex; width: 72px; gap: 8px; }
        .stat-box { width: 72px; height: 63px; background: rgba(15, 15, 15, 0.9); border: 2px solid rgba(255, 255, 255, 0.4); border-radius: 8px; display: flex; flex-direction: column; align-items: center; justify-content: center; box-shadow: 0 2px 5px rgba(0,0,0,0.5); overflow: hidden; }
        .life-box { border: 3px solid white; height: 72px; }
        
        .stat-value { font-size: 32px; font-weight: bold; line-height: 1; display: inline-block; transition: color 0.3s; }
        .life-box .stat-value { font-size: 45px; }
        .stat-label { font-size: 11px; color: #aaa; font-weight: bold; letter-spacing: 1px; }
        
        /* ANIMACIONES */
        .roll-up { animation: rollUpAnim 0.3s ease-in-out; }
        @keyframes rollUpAnim {
            0% { transform: translateY(0); opacity: 1; }
            49% { transform: translateY(-25px); opacity: 0; }
            50% { transform: translateY(25px); opacity: 0; color: #4ade80; }
            100% { transform: translateY(0); opacity: 1; }
        }
        .roll-down { animation: rollDownAnim 0.3s ease-in-out; }
        @keyframes rollDownAnim {
            0% { transform: translateY(0); opacity: 1; }
            49% { transform: translateY(25px); opacity: 0; }
            50% { transform: translateY(-25px); opacity: 0; color: #f87171; } 
            100% { transform: translateY(0); opacity: 1; }
        }
    </style>
</head>
<body>
    <div class="player-container top-left" id="player-0">
        <div class="skull-overlay-top" id="skull-0">💀</div>
        <div class="name-banner" id="banner-0"><span class="crown-top-left" id="crown-0">👑</span><span class="name-text" id="name-0"></span></div>
        <div class="stats">
            <div class="stat-box life-box"><span class="stat-value" id="life-0"></span><span class="stat-label">VIDA</span></div>
            <div class="stat-box"><span class="stat-value" id="poison-0"></span><span class="stat-label">VENENO</span></div>
            <div class="stat-box"><span class="stat-value" id="cmd-dmg-0"></span><span class="stat-label">DAÑO C.</span></div>
            <div class="stat-box"><span class="stat-value" id="cmd-cast-0"></span><span class="stat-label">CAST C.</span></div>
        </div>
    </div>
    <div class="player-container top-right" id="player-1">
        <div class="skull-overlay-top" id="skull-1">💀</div>
        <div class="name-banner" id="banner-1"><span class="crown-top-right" id="crown-1">👑</span><span class="name-text" id="name-1"></span></div>
        <div class="stats">
            <div class="stat-box life-box"><span class="stat-value" id="life-1"></span><span class="stat-label">VIDA</span></div>
            <div class="stat-box"><span class="stat-value" id="poison-1"></span><span class="stat-label">VENENO</span></div>
            <div class="stat-box"><span class="stat-value" id="cmd-dmg-1"></span><span class="stat-label">DAÑO C.</span></div>
            <div class="stat-box"><span class="stat-value" id="cmd-cast-1"></span><span class="stat-label">CAST C.</span></div>
        </div>
    </div>
    <div class="player-container bottom-right" id="player-2">
        <div class="skull-overlay-bottom" id="skull-2">💀</div>
        <div class="name-banner" id="banner-2"><span class="crown-bottom-right" id="crown-2">👑</span><span class="name-text" id="name-2"></span></div>
        <div class="stats">
            <div class="stat-box life-box"><span class="stat-value" id="life-2"></span><span class="stat-label">VIDA</span></div>
            <div class="stat-box"><span class="stat-value" id="poison-2"></span><span class="stat-label">VENENO</span></div>
            <div class="stat-box"><span class="stat-value" id="cmd-dmg-2"></span><span class="stat-label">DAÑO C.</span></div>
            <div class="stat-box"><span class="stat-value" id="cmd-cast-2"></span><span class="stat-label">CAST C.</span></div>
        </div>
    </div>
    <div class="player-container bottom-left" id="player-3">
        <div class="skull-overlay-bottom" id="skull-3">💀</div>
        <div class="name-banner" id="banner-3"><span class="crown-bottom-left" id="crown-3">👑</span><span class="name-text" id="name-3"></span></div>
        <div class="stats">
            <div class="stat-box life-box"><span class="stat-value" id="life-3"></span><span class="stat-label">VIDA</span></div>
            <div class="stat-box"><span class="stat-value" id="poison-3"></span><span class="stat-label">VENENO</span></div>
            <div class="stat-box"><span class="stat-value" id="cmd-dmg-3"></span><span class="stat-label">DAÑO C.</span></div>
            <div class="stat-box"><span class="stat-value" id="cmd-cast-3"></span><span class="stat-label">CAST C.</span></div>
        </div>
    </div>

    <script>
        const host = window.location.host;
        const WEBSOCKET_URL = "ws://" + host + "/ws"; 
        const requestedPlayers = parseInt(window.location.pathname.replace('/', '')) || 4;
        let ws;

        function connect() {
            ws = new WebSocket(WEBSOCKET_URL);
            ws.onmessage = (event) => updateUI(JSON.parse(event.data));
            ws.onclose = () => setTimeout(connect, 3000); 
        }

        function animateValue(id, newValue, isCritical = false) {
            const el = document.getElementById(id);
            const current = parseInt(el.innerText);
            
            // Colorear el número si está en estado crítico (ej: Vida 0, Veneno 10)
            if (isCritical) { el.style.color = '#f87171'; } 
            else { el.style.color = 'white'; }

            if (isNaN(current) || current === newValue) {
                el.innerText = newValue;
                return;
            }
            const isUp = newValue > current;
            el.classList.remove('roll-up', 'roll-down');
            void el.offsetWidth; 
            el.classList.add(isUp ? 'roll-up' : 'roll-down');
            setTimeout(() => { el.innerText = newValue; }, 150);
        }

        function updateUI(data) {
            for (let i = 0; i < 4; i++) {
                const container = document.getElementById(`player-${i}`);
                if (i < requestedPlayers && i < data.activePlayerCount) {
                    container.style.opacity = 1; 
                    const player = data.players[i];
                    
                    const banner = document.getElementById(`banner-${i}`);
                    document.getElementById(`name-${i}`).innerText = player.name;
                    
                    // LÓGICA DE DERROTA
                    if (player.isDead) {
                        container.classList.add('dead-state');
                        document.getElementById(`skull-${i}`).style.display = 'block';
                    } else {
                        container.classList.remove('dead-state');
                        document.getElementById(`skull-${i}`).style.display = 'none';
                    }

                    if (player.isMonarch && !player.isDead) {
                        banner.classList.add('monarch-active');
                        document.getElementById(`crown-${i}`).style.display = 'inline';
                    } else {
                        banner.classList.remove('monarch-active');
                        document.getElementById(`crown-${i}`).style.display = 'none';
                    }
                    
                    if (player.imageBase64) {
                        banner.style.backgroundImage = `linear-gradient(rgba(0,0,0,0.4), rgba(0,0,0,0.4)), url('data:image/jpeg;base64,${player.imageBase64}')`;
                        banner.style.backgroundColor = 'transparent';
                    } else {
                        banner.style.backgroundImage = 'none';
                        banner.style.backgroundColor = player.color;
                    }

                    // Enviamos si el número alcanzó el umbral crítico para pintarlo de rojo
                    animateValue(`life-${i}`, player.life, player.life <= 0);
                    animateValue(`poison-${i}`, player.poison, player.poison >= 10);
                    animateValue(`cmd-dmg-${i}`, player.commanderDamage, player.commanderDamage >= 21);
                    animateValue(`cmd-cast-${i}`, player.commanderCast);
                    
                } else {
                    container.style.opacity = 0; 
                }
            }
        }
        connect();
    </script>
</body>
</html>
    ''';
  }
}