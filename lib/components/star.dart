import 'dart:async';
import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

class Star extends CircleComponent with HasGameReference {
  final Random _random = Random();
  static const double _maxSize = 3.0;
  late double speed;
  @override
  Future<void> onLoad() {
    final starSize = 1.0 + _random.nextDouble() * (_maxSize - 1.0);
    size = Vector2.all(starSize * 1.5); // Make stars 1.5x larger for visibility
    position = Vector2(
      _random.nextDouble() * game.size.x,
      _random.nextDouble() * game.size.y,
    );
    speed=starSize*(40+_random.nextInt(10));
    // Make stars much more visible - increase opacity significantly
    final baseOpacity = 0.5 + (starSize / _maxSize) * 0.5; // Range from 0.5 to 1.0
    paint.color=Color.fromRGBO(255,255,255,baseOpacity);
    return super.onLoad();
  }
  @override
  void update(double dt) {
    super.update(dt);
    // Optimized position update
    position.y += speed * dt;
    // Only recalculate random when star goes off screen
    if (position.y > game.size.y + size.y / 2) {
      position.y = -size.y / 2;
      position.x = _random.nextDouble() * game.size.x;
    }
  }
}
