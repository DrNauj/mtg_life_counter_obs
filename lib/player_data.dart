// player_data.dart
import 'package:flutter/material.dart';

class PlayerData {
  String name;
  Color color;
  String? imagePath; 
  int life;
  int poison;
  Map<String, int> commanderDamages; // <-- NUEVO: Guarda el daño por cada oponente
  int commanderCast;
  bool isDead; // <-- NUEVO: Indica si el jugador ha sido eliminado

  PlayerData({
    required this.name,
    required this.color,
    this.imagePath,
    required this.life,
    this.poison = 0,
    Map<String, int>? commanderDamages,
    this.commanderCast = 0,
    this.isDead = false, // por defecto, el jugador no está eliminado
  }) : commanderDamages = commanderDamages ?? {};

  // Calcula automáticamente cuál es el daño más alto recibido por un solo comandante
  int get highestCommanderDamage {
    if (commanderDamages.isEmpty) return 0;
    int maxDmg = 0;
    for (var v in commanderDamages.values) {
      if (v > maxDmg) maxDmg = v;
    }
    return maxDmg;
  }

  void reset(int startingLife) {
    life = startingLife;
    poison = 0;
    commanderDamages.clear(); // Limpiamos la lista de daños
    commanderCast = 0;
    isDead = false; // Reseteamos el estado de eliminación
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'color': color.value,
        'imagePath': imagePath,
        'life': life,
        'poison': poison,
        'commanderDamages': commanderDamages,
        'commanderCast': commanderCast,
        'isDead': isDead,
      };

  factory PlayerData.fromJson(Map<String, dynamic> json) {
    return PlayerData(
      name: json['name'],
      color: Color(json['color']),
      imagePath: json['imagePath'],
      life: json['life'],
      poison: json['poison'],
      // Evitamos errores si cargan una partida vieja
      commanderDamages: json['commanderDamages'] != null 
          ? Map<String, int>.from(json['commanderDamages']) 
          : {},
      commanderCast: json['commanderCast'],
      isDead: json['isDead'] ?? false, // Cargamos el estado de eliminación
    );
  }
}