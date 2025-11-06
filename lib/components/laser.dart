import 'dart:async';
import 'dart:math';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:game_project/components/asteriod.dart';
import 'package:game_project/components/boss_asteroid.dart';

class Laser extends SpriteComponent with HasGameReference,CollisionCallbacks{
  static const double _speed = 500.0;
  late final Vector2 _direction; // Cached direction vector for performance
  
  Laser({required super.position, super.angle = 0.0}) 
    : super(size: Vector2.all(10), priority: 20) {
    // Pre-calculate direction vector to avoid repeated sin/cos calls
    _direction = Vector2(sin(angle), -cos(angle));
  }
  
  @override
  FutureOr<void> onLoad() async {
    sprite = await game.loadSprite('laser.png');
    add(RectangleHitbox());
    return super.onLoad();
  }

  @override
  void update(double dt) {
    // Use cached direction vector for better performance
    position += _direction * _speed * dt;
    super.update(dt);
    
    // Optimized bounds checking - check multiple conditions at once
    if (position.x < -size.x || 
        position.x > game.size.x + size.x ||
        position.y < -size.y ||
        position.y > game.size.y + size.y) {
      removeFromParent();
    }
  }
  
  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollision(intersectionPoints, other);
    if (other is Asteroid) {
      removeFromParent();
      other.reduceHealth();
    } else if (other is BossAsteroid) {
      removeFromParent();
      other.reduceHealth();
    }
  }
}
