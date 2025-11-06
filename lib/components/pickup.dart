import 'dart:async';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/animation.dart';
import 'package:game_project/game.dart';

enum PickupType{
  bomb,laser,shield,speed,rapidFire
}

class Pickup extends SpriteComponent with HasGameReference<Mygame>{
  late final PickupType pickUp;
  Pickup({required this.pickUp,required super.position}):super(size: Vector2.all(100),anchor: Anchor.center);

  @override
  FutureOr<void> onLoad() async{
    // Handle missing sprites - use available ones as fallback
    String spriteName = pickUp.name;
    if (spriteName == 'speed' || spriteName == 'rapidFire') {
      spriteName = 'laser'; // Use laser pickup sprite as fallback
    }
    sprite=await game.loadSprite('${spriteName}_pickup.png');
    add(CircleHitbox());
    // Enhanced pulsing animation for better visibility
    add(ScaleEffect.to(
      Vector2.all(1.3), // Increased from 1.2
      EffectController(
        duration: 0.8, // Slower pulse for better visibility
        alternate: true,
        infinite: true,
        curve: Curves.easeInOut,
      ),
    ));
    
    // Add rotation effect for better appeal
    add(RotateEffect.to(
      0.2, // Small rotation
      EffectController(
        duration: 2.0,
        infinite: true, // Use infinite instead of repeatCount
        curve: Curves.linear,
      ),
    ));
    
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