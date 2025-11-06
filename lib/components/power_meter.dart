import 'dart:async';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:game_project/game.dart';

class PowerMeter extends Component with HasGameReference<Mygame> {
  late final TextComponent _laserText;
  late final TextComponent _speedText;
  
  @override
  Future<void> onLoad() async {
    await super.onLoad();
    
    // Laser power indicator
    _laserText = TextComponent(
      text: '',
      position: Vector2(game.size.x * 0.82, 80),
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.cyan,
          fontSize: 16,
          fontWeight: FontWeight.bold,
          shadows: [
            Shadow(
              color: Colors.black,
              blurRadius: 3,
              offset: Offset(1, 1),
            ),
          ],
        ),
      ),
      anchor: Anchor.topLeft,
    );
    add(_laserText);
    
    // Speed boost indicator
    _speedText = TextComponent(
      text: '',
      position: Vector2(game.size.x * 0.82, 100),
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.yellow,
          fontSize: 16,
          fontWeight: FontWeight.bold,
          shadows: [
            Shadow(
              color: Colors.black,
              blurRadius: 3,
              offset: Offset(1, 1),
            ),
          ],
        ),
      ),
      anchor: Anchor.topLeft,
    );
    add(_speedText);
  }

  @override
  void update(double dt) {
    super.update(dt);
    
    // Update power indicators
    final player = game.player;
    if (player != null && player.isMounted) {
      // Check laser status
      final laserActive = player.hasLaserTriple;
      _laserText.text = laserActive 
          ? 'LASER: ${player.laserTimeRemaining.toStringAsFixed(1)}s' 
          : '';
      
      // Check speed boost status
      final speedActive = player.hasSpeedBoost;
      _speedText.text = speedActive 
          ? 'SPEED: ${player.speedTimeRemaining.toStringAsFixed(1)}s' 
          : '';
    } else {
      _laserText.text = '';
      _speedText.text = '';
    }
  }
}
