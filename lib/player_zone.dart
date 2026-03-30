// player_zone.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'game_state.dart';
import 'player_data.dart';

enum ActiveCounter { life, poison, commanderDamage, commanderCast }

class PlayerZone extends StatefulWidget {
  final int index;
  final bool isWideLayout;

  const PlayerZone({
    required this.index,
    required this.isWideLayout,
  });

  @override
  _PlayerZoneState createState() => _PlayerZoneState();
}

class _PlayerZoneState extends State<PlayerZone> {
  double dragAccumulator = 0;
  ActiveCounter currentCounter = ActiveCounter.life;

  void _showNameEditDialog(BuildContext context, GameState gameState, PlayerData player) {
    TextEditingController nameController = TextEditingController(text: player.name);
    Color tempColor = player.color; 
    String? tempImagePath = player.imagePath;

    List<Color> colorPalette = [
      Colors.red[600]!, Colors.blue[700]!, Colors.green[600]!, Colors.amber[400]!,
      Colors.purple[600]!, Colors.orange[600]!, Colors.pink[600]!, Colors.teal[600]!,
      Colors.brown[600]!, Colors.blueGrey[800]! 
    ];

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text("Configurar Jugador"),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      autofocus: true,
                      decoration: InputDecoration(hintText: "Nombre"),
                      textCapitalization: TextCapitalization.characters,
                    ),
                    SizedBox(height: 15),
                    
                    // --- BOTÓN DEL MONARCA ---
                    ElevatedButton.icon(
                      icon: Icon(Icons.emoji_events, color: Colors.amber),
                      label: Text(gameState.monarchIndex == widget.index ? "Ya es el Monarca" : "Reclamar Monarca", style: TextStyle(color: Colors.white)),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.black45),
                      onPressed: gameState.monarchIndex == widget.index ? null : () {
                        gameState.setMonarch(widget.index);
                        Navigator.pop(context);
                      },
                    ),
                    SizedBox(height: 10),

                    // --- NUEVO: BOTÓN DE RENDIRSE / DERROTA ---
                    ElevatedButton.icon(
                      icon: Icon(player.isDead ? Icons.favorite : Icons.dangerous, color: player.isDead ? Colors.green : Colors.redAccent),
                      label: Text(player.isDead ? "Revivir Jugador" : "Declarar Derrota", style: TextStyle(color: Colors.white)),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.black45),
                      onPressed: () {
                        gameState.togglePlayerDeath(widget.index);
                        Navigator.pop(context);
                      },
                    ),

                    SizedBox(height: 20),
                    ElevatedButton.icon(
                      icon: Icon(Icons.image),
                      label: Text("Elegir Arte de Comandante"),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.grey[800]),
                      onPressed: () async {
                        final ImagePicker picker = ImagePicker();
                        final XFile? image = await picker.pickImage(source: ImageSource.gallery);
                        if (image != null) {
                          setState(() { tempImagePath = image.path; });
                        }
                      },
                    ),
                    if (tempImagePath != null) 
                       Padding(
                         padding: const EdgeInsets.only(top: 8.0),
                         child: Text("¡Imagen cargada!", style: TextStyle(color: Colors.green, fontSize: 12)),
                       ),

                    SizedBox(height: 20),
                    Text("O elegir Color Sólido:", style: TextStyle(fontWeight: FontWeight.bold)),
                    SizedBox(height: 10),
                    Wrap(
                      spacing: 10, runSpacing: 10, alignment: WrapAlignment.center,
                      children: colorPalette.map((color) {
                        return GestureDetector(
                          onTap: () {
                            setState(() { 
                              tempColor = color; 
                              tempImagePath = null; 
                            }); 
                          },
                          child: Container(
                            width: 35, height: 35,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: (tempColor == color && tempImagePath == null) ? Colors.white : Colors.transparent,
                                width: 3,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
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
                    gameState.updatePlayerName(widget.index, nameController.text);
                    if (tempImagePath != null) {
                      gameState.updatePlayerImage(widget.index, tempImagePath!);
                    } else {
                      gameState.updatePlayerColor(widget.index, tempColor);
                    }
                    Navigator.pop(context);
                  },
                  child: Text("Guardar", style: TextStyle(color: Colors.green)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // --- NUEVO POPUP ESTILIZADO DE DAÑO ESPECÍFICO ---
  void _showCommanderDamageDialog(BuildContext context, GameState gameState, PlayerData player) {
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: Colors.grey[900],
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              title: Text("Daño de Comandante Recibido", textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 18)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(gameState.activePlayerCount, (i) {
                  if (i == widget.index) return SizedBox.shrink(); // No te puedes hacer daño a ti mismo
                  
                  PlayerData opponent = gameState.players[i];
                  int dmg = player.commanderDamages[i.toString()] ?? 0;
                  
                  return Container(
                    margin: EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: opponent.color.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: opponent.color, width: 2)
                    ),
                    child: ListTile(
                      title: Text(opponent.name, style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: Icon(Icons.remove_circle_outline, color: Colors.white70),
                            onPressed: () {
                              gameState.updateSpecificCommanderDamage(widget.index, i, -1);
                              setState(() {}); // Refresca el popup
                            },
                          ),
                          SizedBox(width: 8),
                          Text('$dmg', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                          SizedBox(width: 8),
                          IconButton(
                            icon: Icon(Icons.add_circle, color: Colors.white),
                            onPressed: () {
                              gameState.updateSpecificCommanderDamage(widget.index, i, 1);
                              setState(() {});
                            },
                          ),
                        ],
                      )
                    ),
                  );
                }),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text("Hecho", style: TextStyle(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 16)),
                )
              ],
            );
          }
        );
      }
    );
  }

  void _updateActiveCounter(GameState gameState, int amount) {
    switch (currentCounter) {
      case ActiveCounter.life: gameState.updateLife(widget.index, amount); break;
      case ActiveCounter.poison: gameState.updatePoison(widget.index, amount); break;
      case ActiveCounter.commanderDamage: 
        // Ya no hace nada con el drag general, forzamos a usar el popup
        break;
      case ActiveCounter.commanderCast: gameState.updateCommanderCast(widget.index, amount); break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final gameState = Provider.of<GameState>(context);
    final player = gameState.players[widget.index];

    int displayValue;
    switch (currentCounter) {
      case ActiveCounter.life: displayValue = player.life; break;
      case ActiveCounter.poison: displayValue = player.poison; break;
      case ActiveCounter.commanderDamage: displayValue = player.highestCommanderDamage; break;
      case ActiveCounter.commanderCast: displayValue = player.commanderCast; break;
    }

    // <-- NUEVO: EFECTO DE BORDE BRILLANTE PARA EL MONARCA -->
    bool isMonarch = gameState.monarchIndex == widget.index;

    // Usamos Stack para superponer la calavera si está muerto
    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            color: player.isDead ? Colors.grey[900] : player.color, // Se pone gris si muere
            image: player.imagePath != null
                ? DecorationImage(
                    image: FileImage(File(player.imagePath!)), 
                    fit: BoxFit.cover, 
                    // Si está muerto, oscurecemos la imagen un 85%. Si no, un 40% normal.
                    colorFilter: ColorFilter.mode(Colors.black.withOpacity(player.isDead ? 0.85 : 0.4), BlendMode.darken), 
                  )
                : null,
            border: Border.all(
              color: isMonarch && !player.isDead ? Colors.amber : Colors.black87, 
              width: isMonarch && !player.isDead ? 4 : 2
            ),
            boxShadow: isMonarch && !player.isDead 
                ? [BoxShadow(color: Colors.amber.withOpacity(0.8), blurRadius: 15, spreadRadius: 3)] 
                : [],
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (widget.isWideLayout) {
                return _buildTemplateForTwoPlayers(constraints, player, displayValue, gameState);
              } else {
                return _buildTemplateForMultiPlayers(constraints, player, displayValue, gameState);
              }
            },
          ),
        ),

        // ICONO GIGANTE DE DERROTA
        if (player.isDead)
          Center(
            child: IgnorePointer( // IgnorePointer permite que sigas deslizando el dedo "a través" de la calavera
              child: Icon(Icons.dangerous, size: 120, color: Colors.redAccent.withOpacity(0.6)),
            ),
          ),
      ],
    );
  }

  Widget _buildNameArea(BoxConstraints constraints, PlayerData player, GameState gameState) {
    return SizedBox(
      height: constraints.maxHeight * 0.15,
      child: GestureDetector(
        onTap: () => _showNameEditDialog(context, gameState, player),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                player.name.toUpperCase(),
                style: TextStyle(
                  fontSize: constraints.maxWidth, 
                  fontWeight: FontWeight.bold, 
                  color: Colors.white,
                  shadows: [Shadow(color: Colors.black, blurRadius: 4)], 
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTemplateForTwoPlayers(BoxConstraints constraints, PlayerData player, int displayValue, GameState gameState) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 20.0),
      child: Column(
        children: [
          _buildNameArea(constraints, player, gameState),
          
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              // --- NUEVO: 1 TOQUE SUMA 1, MANTENER RESTA 1 ---
              onTap: () {
                if (currentCounter == ActiveCounter.commanderDamage) {
                  _showCommanderDamageDialog(context, gameState, player);
                } else {
                  _updateActiveCounter(gameState, 1);
                }
              },
              onLongPress: () {
                if (currentCounter != ActiveCounter.commanderDamage) {
                  _updateActiveCounter(gameState, -1);
                }
              },
              onVerticalDragUpdate: (details) {
                if (currentCounter == ActiveCounter.commanderDamage) return; // Bloquea arrastre en daño
                dragAccumulator += details.delta.dy;
                if (dragAccumulator < -45) { _updateActiveCounter(gameState, 1); dragAccumulator = 0; }
                else if (dragAccumulator > 45) { _updateActiveCounter(gameState, -1); dragAccumulator = 0; }
              },
              onVerticalDragEnd: (_) { dragAccumulator = 0; },
              child: Center(
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: Text(
                    // Si está en Daño de C., mostramos un hint visual de que debe tocar
                    currentCounter == ActiveCounter.commanderDamage && displayValue == 0
                        ? 'TOCAR' 
                        : '$displayValue',
                    style: TextStyle(
                      fontSize: currentCounter == ActiveCounter.commanderDamage && displayValue == 0 ? constraints.maxHeight * 0.2 : constraints.maxHeight * 0.6, 
                      fontWeight: FontWeight.bold, 
                      color: Colors.white,
                      shadows: [Shadow(color: Colors.black, blurRadius: 10)], 
                    ),
                  ),
                ),
              ),
            ),
          ),
          
          SizedBox(
            height: constraints.maxHeight * 0.20,
            width: constraints.maxWidth,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Expanded(child: _buildSwitchButton(ActiveCounter.life, Icons.favorite, "VIDA")),
                Expanded(child: _buildSwitchButton(ActiveCounter.poison, Icons.coronavirus, "VENENO")),
                Expanded(child: _buildSwitchButton(ActiveCounter.commanderDamage, Icons.shield, "DAÑO C.")),
                Expanded(child: _buildSwitchButton(ActiveCounter.commanderCast, Icons.bolt, "CAST C.")),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTemplateForMultiPlayers(BoxConstraints constraints, PlayerData player, int displayValue, GameState gameState) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 8.0),
      child: Row( 
        children: [
          Expanded( 
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,            
              children: [
                _buildNameArea(constraints, player, gameState),

                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      if (currentCounter == ActiveCounter.commanderDamage) {
                        _showCommanderDamageDialog(context, gameState, player);
                      } else {
                        _updateActiveCounter(gameState, 1);
                      }
                    },
                    onLongPress: () {
                      if (currentCounter != ActiveCounter.commanderDamage) {
                        _updateActiveCounter(gameState, -1);
                      }
                    },
                    onVerticalDragUpdate: (details) {
                      if (currentCounter == ActiveCounter.commanderDamage) return;
                      dragAccumulator += details.delta.dy;
                      if (dragAccumulator < -25) { _updateActiveCounter(gameState, 1); dragAccumulator = 0; }
                      else if (dragAccumulator > 25) { _updateActiveCounter(gameState, -1); dragAccumulator = 0; }
                    },
                    onVerticalDragEnd: (_) { dragAccumulator = 0; },
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: Text(
                          currentCounter == ActiveCounter.commanderDamage && displayValue == 0 ? 'TOCAR' : '$displayValue',
                          style: TextStyle(
                            fontSize: currentCounter == ActiveCounter.commanderDamage && displayValue == 0 ? constraints.maxHeight * 0.2 : constraints.maxHeight * 0.6, 
                            fontWeight: FontWeight.bold, 
                            color: Colors.white,
                            shadows: [Shadow(color: Colors.black, blurRadius: 10)], 
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: constraints.maxHeight,
            width: constraints.maxWidth * 0.25, 
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [ 
                Expanded(child: _buildSwitchButton(ActiveCounter.life, Icons.favorite, "VIDA", showText: false)),
                Expanded(child: _buildSwitchButton(ActiveCounter.poison, Icons.coronavirus, "VENENO", showText: false)),
                Expanded(child: _buildSwitchButton(ActiveCounter.commanderDamage, Icons.shield, "DAÑO", showText: false)),
                Expanded(child: _buildSwitchButton(ActiveCounter.commanderCast, Icons.bolt, "CAST", showText: false)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSwitchButton(ActiveCounter type, IconData icon, String label, {bool showText = true}) {
    bool isActive = currentCounter == type;
    Color color = isActive ? Colors.white : Colors.white60;

    final externalMargin = showText 
        ? const EdgeInsets.all(4) 
        : const EdgeInsets.symmetric(vertical: 2, horizontal: 1); 

    final internalPadding = showText 
        ? const EdgeInsets.symmetric(horizontal: 4, vertical: 2) 
        : const EdgeInsets.all(1); 

    return GestureDetector(
      onTap: () { setState(() { currentCounter = type; }); },
      child: Container(
        margin: externalMargin, 
        padding: internalPadding, 
        decoration: BoxDecoration(
          color: isActive ? Colors.black38 : Colors.transparent, 
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: isActive ? Colors.white : Colors.transparent, width: 2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min, 
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.contain,
                child: Icon(icon, color: color), 
              ),
            ),
            if (showText) SizedBox(height: 2),
            if (showText)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: TextStyle(color: color, fontWeight: isActive ? FontWeight.bold : FontWeight.normal),
                ),
              ),
          ],
        ),
      ),
    );
  }
}