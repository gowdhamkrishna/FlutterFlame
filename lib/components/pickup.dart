import 'dart:async';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:game_project/game.dart';

enum PickupType{
  bomb,laser,shield
}

class Pickup extends SpriteComponent with HasGameReference<Mygame>{
  late final PickupType pickUp;
  Pickup({required this.pickUp,required super.position}):super(size: Vector2.all(100),anchor: Anchor.center);

  @override
  FutureOr<void> onLoad() async{
    sprite=await game.loadSprite('${pickUp.name}_pickup.png');
    add(CircleHitbox());
    add(ScaleEffect.to(Vector2.all(1.2), EffectController(duration: 0.6,alternate: true,infinite: true)));
    return super.onLoad();
  }

  @override
  void update(double dt) {
    super.update(dt);
    // Optimized movement calculation
    position.y += 300 * dt;
    
    // Optimized bounds check
    if (position.y > game.size.y + size.y / 2) {
      removeFromParent();
    }
  }
  
}