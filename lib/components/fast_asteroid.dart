import 'dart:math';
import 'package:flame/components.dart';
import 'package:game_project/components/asteriod.dart';

class FastAsteroid extends Asteroid {
  FastAsteroid({required super.position, required double size}) : super(size: size);
  
  @override
  Vector2 generateVelocity() {
    final random = Random();
    final force = 120.0 / size.x;
    return Vector2(
      random.nextDouble() * 150 - 75, // More horizontal movement
      150 + random.nextDouble() * 80, // Faster downward speed
    ) * force;
  }
}
