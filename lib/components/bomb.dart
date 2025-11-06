import 'dart:async';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/material.dart';
import 'package:game_project/components/asteriod.dart';
import 'package:game_project/components/boss_asteroid.dart';
import 'package:game_project/game.dart';

class Bomb extends SpriteComponent
    with HasGameReference<Mygame>, CollisionCallbacks {
  Bomb({required super.position})
    : super(size: Vector2.all(1),priority: -1, anchor: Anchor.center);
  @override
  FutureOr<void> onLoad() async {
    sprite = await game.loadSprite('bomb.png');
    game.audioManager.playSound('fire');
    add(CircleHitbox(isSolid: true));
    add(
      SequenceEffect([
        SizeEffect.to(
          Vector2.all(800),
          EffectController(duration: 1.0, curve: Curves.easeOut),
        ),
        OpacityEffect.fadeOut(EffectController(duration: 1.0)),
      RemoveEffect()
      ]),
    );
    return super.onLoad();
  }
  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    if(other is Asteroid){
      other.reduceHealth();
    } else if(other is BossAsteroid){
      // Boss takes more damage from bomb
      other.reduceHealth();
      other.reduceHealth();
    }
    super.onCollision(intersectionPoints, other);
  }
}
