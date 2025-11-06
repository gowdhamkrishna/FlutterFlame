import 'dart:async';
import 'dart:math';
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame/image_composition.dart';
import 'package:flutter/animation.dart';
import 'package:game_project/components/explosion.dart';
import 'package:game_project/components/asteroid_trail.dart';
import 'package:game_project/game.dart';

class Asteroid extends SpriteComponent with HasGameReference<Mygame> {
  static const double _maxSize = 120;
  final Random _random = Random();
  late final Vector2 _velocity;
  late final Vector2 _originalVelocity = Vector2.zero();
  late final double _spinSpeed;
  late double _health;
  final double _maxHealth = 3;
  final int number;
  bool _isknockedBack = false;

  Asteroid({required super.position, double size = _maxSize})
    : number = Random().nextInt(3),
      super(size: Vector2.all(size), anchor: Anchor.topCenter, priority: -1) {
    _velocity = _generateVelocity();
    _originalVelocity.setFrom(_velocity);
    _spinSpeed = _random.nextDouble() * 1.5 - 0.75;
    _health = size / _maxSize * _maxHealth;
    add(CircleHitbox(collisionType: CollisionType.passive));
  }

  @override
  Future<void> onLoad() async {
    sprite = await game.loadSprite('asteroid${number + 1}.png');
  }

  @override
  void update(double dt) {
    super.update(dt);
    position += _velocity * dt;
    angle += dt * _spinSpeed;
    
    // Add trail effect occasionally for visual appeal
    if (_random.nextDouble() > 0.85) {
      game.add(AsteroidTrail(
        position: position.clone(),
        trailColor: const Color(0x66FFFFFF),
      ));
    }

    // Optimized bounds checking - combine conditions
    if (position.y > game.size.y + size.y) {
      removeFromParent();
      return;
    }
    
    if (_health <= 0) {
      final killPos = position.clone();
      removeFromParent();
      _createEffect();
      _splitAsteroid();
      game.updateScore(1, killPosition: killPos);
      
      // Reduced screen shake for better performance
      game.addScreenShake(6.0, 0.12);
      return;
    }
    
    // Wrap around screen horizontally
    if (position.x > game.size.x + size.x) {
      position.x = -size.x - 20;
    } else if (position.x < -size.x) {
      position.x = game.size.x + size.x;
    }
  }

  Vector2 _generateVelocity() {
    final force = _maxSize / size.x;
    return Vector2(
          _random.nextDouble() * 120 - 60,
          100 + _random.nextDouble() * 50,
        ) *
        force;
  }

  void reduceHealth() {
    game.audioManager.playSound('hit');
    _health -= 1;
    flashWhite();
    moveWhenHit();
    
    // Screen shake for better game feel
    game.addScreenShake(2.0, 0.08);
  }

  void flashWhite() {
    final ColorEffect flashEffect = ColorEffect(
      Color.fromRGBO(255, 109, 109, 1),
      EffectController(alternate: true, duration: 0.2, curve: Curves.linear),
      opacityTo: 0.7,
    );
    add(flashEffect);
  }

  void moveWhenHit() {
    if (_isknockedBack) return;
    _isknockedBack = true;
    _velocity.setZero();
    final MoveEffect knockEffect = MoveByEffect(
      Vector2(0, -20),
      EffectController(duration: 0.1),
      onComplete: _completeHit,
    );
    add(knockEffect);
  }

  void _completeHit() {
    _velocity.setFrom(_originalVelocity);
    _isknockedBack = false;
  }

  void _createEffect() {
    // Enhanced explosion based on asteroid size
    final explosionType = size.x > 80 
        ? ExplosionType.fire 
        : (size.x > 40 ? ExplosionType.smoke : ExplosionType.dust);
    
    Explosion explosion = Explosion(
      position: position.clone(),
      explsionSize: size.x * 1.2, // Slightly larger explosion
      explosion: explosionType,
    );
    game.add(explosion);
  }
  void _splitAsteroid(){
    if (size.x<=_maxSize/3) {
      return;
    }
    // Reduced split count from 3 to 2 for better performance
    for (var i = 0; i < 2; i++) {
      final Asteroid asteroid=Asteroid(position: position.clone()
      ,size:size.x-_maxSize/3 
      );
      game.add(asteroid);
    }

  }
}
