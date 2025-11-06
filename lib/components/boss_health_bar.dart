import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:game_project/components/boss_asteroid.dart';
import 'package:game_project/game.dart';

class BossHealthBar extends Component with HasGameReference<Mygame> {
  late RectangleComponent _backgroundBar;
  late RectangleComponent _healthBar;
  BossAsteroid? _boss;
  double _lastHealth = 0.0;

  BossHealthBar() : super();

  void setBoss(BossAsteroid boss) {
    _boss = boss;
    _lastHealth = boss.health;
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    
    // Background bar
    _backgroundBar = RectangleComponent(
      size: Vector2(game.size.x * 0.6, 10),
      position: Vector2(game.size.x * 0.2, 60),
      paint: Paint()..color = Colors.black.withValues(alpha: 0.7),
    );
    add(_backgroundBar);
    
    // Health bar
    _healthBar = RectangleComponent(
      size: Vector2(game.size.x * 0.6, 10),
      position: Vector2(game.size.x * 0.2, 60),
      paint: Paint()..color = Colors.red,
      anchor: Anchor.centerLeft,
    );
    add(_healthBar);
  }

  @override
  void update(double dt) {
    super.update(dt);
    
    if (_boss != null && _boss!.isMounted) {
      final currentHealth = _boss!.health;
      final maxHealth = _boss!.maxHealth;
      final healthPercent = (currentHealth / maxHealth).clamp(0.0, 1.0);
      
      // Update health bar size
      _healthBar.size.x = game.size.x * 0.6 * healthPercent;
      
      // Change color based on health
      if (healthPercent > 0.6) {
        _healthBar.paint.color = Colors.green;
      } else if (healthPercent > 0.3) {
        _healthBar.paint.color = Colors.yellow;
      } else {
        _healthBar.paint.color = Colors.red;
      }
      
      // Remove if boss is dead
      if (currentHealth <= 0 || !_boss!.isMounted) {
        removeFromParent();
      }
      
      _lastHealth = currentHealth;
    } else {
      removeFromParent();
    }
  }
}

