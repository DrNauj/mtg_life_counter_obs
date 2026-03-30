// dice_overlay.dart
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

class DiceOverlay extends StatefulWidget {
  final int playerCount;

  const DiceOverlay({required this.playerCount});

  @override
  _DiceOverlayState createState() => _DiceOverlayState();
}

class _DiceOverlayState extends State<DiceOverlay> {
  final Random _random = Random();
  late List<int> _finalResults;
  late List<int> _currentDisplay;
  bool _isRolling = true;
  int _maxScore = 0;

  @override
  void initState() {
    super.initState();
    _currentDisplay = List.generate(widget.playerCount, (_) => 6); // Empiezan en 20
    _calculateWinner();
    _startRollAnimation();
  }

  // Genera resultados del 1 al 20, asegurando que no haya empates en el 1er lugar
  void _calculateWinner() {
    bool hasTie = true;
    while (hasTie) {
      _finalResults = List.generate(widget.playerCount, (_) => _random.nextInt(6) + 1);
      _maxScore = _finalResults.reduce(max);
      
      // Contamos cuántos sacaron el puntaje máximo
      int maxScoreCount = _finalResults.where((score) => score == _maxScore).length;
      if (maxScoreCount == 1) {
        hasTie = false; // Hay un ganador único
      }
    }
  }

  void _startRollAnimation() {
    // La animación dura 2 segundos (20 ticks de 100 milisegundos)
    int ticks = 0;
    Timer.periodic(Duration(milliseconds: 100), (timer) {
      setState(() {
        _currentDisplay = List.generate(widget.playerCount, (_) => _random.nextInt(6) + 1);
      });
      
      ticks++;
      if (ticks >= 6) {
        timer.cancel();
        setState(() {
          _isRolling = false;
          _currentDisplay = _finalResults; // Mostramos el resultado final
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Usamos Material transparente para que se vea el fondo oscuro de la app
    return Material(
      color: Colors.transparent,
      // InkWell permite detectar toques en cualquier parte de la pantalla
      child: InkWell(
        // Si sigue rodando, no hace nada. Si ya terminó, un toque cierra la pantalla.
        onTap: _isRolling ? null : () => Navigator.pop(context),
        highlightColor: Colors.transparent,
        splashColor: Colors.transparent,
        child: SafeArea(
          child: Stack(
            children: [
              _buildDiceTableLayout(widget.playerCount),
              if (!_isRolling)
                Center(
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.amber, width: 2),
                    ),
                    child: Text(
                      "¡TOCA PARA CONTINUAR!",
                      style: TextStyle(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // --- REPLICAMOS TU LAYOUT EXACTO PARA QUE LOS DADOS CAIGAN SOBRE LOS JUGADORES ---
  Widget _buildDiceTableLayout(int count) {
    const double centerGap = 80.0; 

    if (count == 2) {
      return Column(
        children: [
          Expanded(child: RotatedBox(quarterTurns: 2, child: _buildDiceZone(1))),
          SizedBox(height: centerGap), 
          Expanded(child: RotatedBox(quarterTurns: 0, child: _buildDiceZone(0))),
        ],
      );
    } else if (count == 3) {
      return Column(
        children: [
          Expanded(
            child: Row(
              children: [
                Expanded(child: RotatedBox(quarterTurns: 1, child: _buildDiceZone(2))),
                Expanded(child: RotatedBox(quarterTurns: 3, child: _buildDiceZone(1))),
              ],
            ),
          ),
          SizedBox(height: centerGap), 
          Expanded(child: RotatedBox(quarterTurns: 0, child: _buildDiceZone(0))),
        ],
      );
    } else if (count == 4) {
      return Column(
        children: [
          Expanded(
            child: Row(
              children: [
                Expanded(child: RotatedBox(quarterTurns: 1, child: _buildDiceZone(3))),
                Expanded(child: RotatedBox(quarterTurns: 3, child: _buildDiceZone(2))),
              ],
            ),
          ),
          SizedBox(height: centerGap),
          Expanded(
            child: Row(
              children: [
                Expanded(child: RotatedBox(quarterTurns: 1, child: _buildDiceZone(1))),
                Expanded(child: RotatedBox(quarterTurns: 3, child: _buildDiceZone(0))),
              ],
            ),
          ),
        ],
      );
    }
    return SizedBox.shrink();
  }

  // --- DIBUJO DEL DADO INDIVIDUAL ---
  Widget _buildDiceZone(int index) {
    bool isWinner = !_isRolling && _currentDisplay[index] == _maxScore;

    return Center(
      child: AnimatedContainer(
        duration: Duration(milliseconds: 300),
        width: isWinner ? 160 : 120, // El dado ganador se hace un poco más grande
        height: isWinner ? 160 : 120,
        decoration: BoxDecoration(
          color: isWinner ? Colors.amber.withOpacity(0.9) : Colors.black87,
          shape: BoxShape.circle,
          border: Border.all(
            color: isWinner ? Colors.white : Colors.white30, 
            width: isWinner ? 5 : 2
          ),
          boxShadow: isWinner 
            ? [BoxShadow(color: Colors.amber, blurRadius: 20, spreadRadius: 5)] 
            : [],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isWinner) Icon(Icons.star, color: Colors.white, size: 30),
            Text(
              '${_currentDisplay[index]}',
              style: TextStyle(
                fontSize: 50, 
                fontWeight: FontWeight.bold, 
                color: isWinner ? Colors.black : Colors.white
              ),
            ),
            if (isWinner) 
              Text("EMPIEZA", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
      ),
    );
  }
}