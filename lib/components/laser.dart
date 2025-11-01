import 'dart:async';
import 'dart:math';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:game_project/components/asteriod.dart';

class Laser extends SpriteComponent with HasGameReference,CollisionCallbacks{

  Laser({required super.position,super.angle=0.0}) : super(size: Vector2.all(10),priority: 20);
  @override
  FutureOr<void> onLoad() async {
    sprite = await game.loadSprite('laser.png');
    add(RectangleHitbox());
    return super.onLoad();
  }

  @override
  void update(double dt) {
position += Vector2(sin(angle), -cos(angle)) * 500 * dt;
    super.update(dt);
    if (position.x<0) {
      removeFromParent();
    }
  }
  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollision(intersectionPoints, other);
    if (other is Asteroid) {
      removeFromParent();
      other.reduceHealth();
    }
  }
}
