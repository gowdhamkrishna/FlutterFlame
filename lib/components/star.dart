import 'dart:async';
import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

class Star extends CircleComponent with HasGameReference {
  final Random _random = Random();
  final int _maxSize = 3;
  late double speed;
  @override
  Future<void> onLoad() {
    size = Vector2.all(1.0 * _random.nextInt(_maxSize));
    position = Vector2(
      _random.nextDouble() * game.size.x,
      _random.nextDouble() * game.size.y,
    );
    speed=size.x*(40+_random.nextInt(10));
    paint.color=Color.fromRGBO(255,255,255,size.x/_maxSize );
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
