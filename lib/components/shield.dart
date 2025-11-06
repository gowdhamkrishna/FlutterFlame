import 'dart:async';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/material.dart';
import 'package:game_project/components/asteriod.dart';
import 'package:game_project/components/boss_asteroid.dart';
import 'package:game_project/game.dart';

class Shield extends SpriteComponent with HasGameReference<Mygame>,CollisionCallbacks{
  Shield():super(size: Vector2.all(200), anchor:Anchor.center);
  @override
  FutureOr<void> onLoad()async {
    sprite=await game.loadSprite('shield.png');
    position=game.player.size/2;
    add(CircleHitbox());
    final ScaleEffect pulsating=ScaleEffect.to(Vector2.all(1.2), EffectController(duration: 10,
    alternate: true,
    infinite: true,
    curve: Curves.bounceInOut
    ));
    add(pulsating);

    final OpacityEffect opacityEffect=OpacityEffect.fadeOut(EffectController(
      duration: 2.0,
      startDelay: 3.0,
    ),
    onComplete: ()  {
      removeFromParent();
      game.player.activeShield=null;
    },
    );
    add(opacityEffect);
    return super.onLoad();

  }
  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    if (other is Asteroid) {
      other.reduceHealth();
    } else if (other is BossAsteroid) {
      other.reduceHealth();
    }
    super.onCollision(intersectionPoints, other);
  }
}