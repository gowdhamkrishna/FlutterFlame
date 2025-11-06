import 'dart:math';
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/material.dart';
import 'package:game_project/components/explosion.dart';
import 'package:game_project/game.dart';

class BossAsteroid extends SpriteComponent with HasGameReference<Mygame> {
  static const double _bossSize = 200.0;
  static const double _maxHealth = 10.0;
  final Random _random = Random();
  late final Vector2 _velocity;
  late final double _spinSpeed;
  late double _health;
  int _flashCount = 0;
  bool _isFlashing = false;

  BossAsteroid({required super.position})
      : super(
          size: Vector2.all(_bossSize),
          anchor: Anchor.center,
          priority: -1,
        ) {
    _velocity = Vector2(
      _random.nextDouble() * 80 - 40,
      50 + _random.nextDouble() * 30,
    );
    _spinSpeed = _random.nextDouble() * 2.0 - 1.0;
    _health = _maxHealth;
  }

  @override
  Future<void> onLoad() async {
    // Use largest asteroid sprite, scaled up
    sprite = await game.loadSprite('asteroid${_random.nextInt(3) + 1}.png');
    add(CircleHitbox(collisionType: CollisionType.passive));
    
    // Add pulsing glow effect for boss
    add(
      SequenceEffect([
        ScaleEffect.to(
          Vector2.all(1.1),
          EffectController(duration: 0.5, curve: Curves.easeInOut),
        ),
        ScaleEffect.to(
          Vector2.all(1.0),
          EffectController(duration: 0.5, curve: Curves.easeInOut),
        ),
      ]),
    );
    
    // Continuous rotation with variable speed
    add(
      RotateEffect.to(
        _spinSpeed,
        EffectController(duration: 2.0, infinite: true),
      ),
    );
    
    return super.onLoad();
  }

  @override
  void update(double dt) {
    super.update(dt);
    position += _velocity * dt;

    // Bounce off screen edges
    if (position.x < size.x / 2 || position.x > game.size.x - size.x / 2) {
      _velocity.x *= -1;
      position.x = position.x.clamp(size.x / 2, game.size.x - size.x / 2);
    }
    
    if (position.y > game.size.y + size.y) {
      removeFromParent();
      return;
    }

    if (_health <= 0) {
      final killPos = position.clone();
      removeFromParent();
      _createBossExplosion();
      game.updateScore(10, killPosition: killPos, isBoss: true); // Big score for boss
      // Removed screen shake for performance
      return;
    }
  }

  void reduceHealth() {
    game.audioManager.playSound('hit');
    _health -= 1;
    
    // Visual feedback - stronger flash for boss
    if (!_isFlashing) {
      _isFlashing = true;
      _flashCount = 0;
      _flashRed();
    }
    
    // Removed screen shake for performance
  }

  void _flashRed() {
    if (_flashCount < 3) {
      add(
        ColorEffect(
          Colors.red,
          EffectController(
            duration: 0.1,
            alternate: true,
            curve: Curves.linear,
          ),
          opacityTo: 0.8,
          onComplete: () {
            _flashCount++;
            if (_flashCount < 3) {
              _flashRed();
            } else {
              _isFlashing = false;
              _flashCount = 0;
            }
          },
        ),
      );
    }
  }

  void _createBossExplosion() {
    // Massive explosion effect for boss
    final explosionCount = 5;
    for (var i = 0; i < explosionCount; i++) {
      final offset = Vector2(
        (i - explosionCount / 2) * 40.0,
        _random.nextDouble() * 60 - 30,
      );
      game.add(
        Explosion(
          position: position + offset,
          explsionSize: _bossSize * 0.8,
          explosion: ExplosionType.fire,
        ),
      );
    }
  }

  double get health => _health;
  double get maxHealth => _maxHealth;
}
