import 'dart:async';
import 'dart:math';
import 'dart:ui' show clampDouble;
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/animation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:game_project/components/asteriod.dart';
import 'package:game_project/components/bomb.dart';
import 'package:game_project/components/explosion.dart';
import 'package:game_project/components/fast_asteroid.dart';
import 'package:game_project/components/laser.dart';
import 'package:game_project/components/pickup.dart';
import 'package:game_project/components/shield.dart';
import 'package:game_project/components/boss_asteroid.dart';
import 'package:game_project/game.dart';

class Player extends SpriteAnimationComponent
    with CollisionCallbacks, HasGameReference<Mygame>, KeyboardHandler {
  static bool _isShooting = false;
  bool _playerDead = false;
  final double _coolTime = 0.2;
  double _previousTime = 0.0;
  final Vector2 _keyboardMovement = Vector2.zero();
  final Random _random = Random();
  late Timer _explosionTimer;
  late Timer _laserTripleTimer;
  late Timer _speedBoostTimer;
  final double _explosionDuration = 1.0;
  double _explosionElapsed = 0.0;
  Shield? activeShield;
  late String _color;
  bool _hasSpeedBoost = false;
  double _baseSpeed = 200.0;
  bool _rapidFire = false;
  late Timer _rapidFireTimer;
  
  // Manual tracking of timer remaining times
  double _laserTimeRemaining = 0.0;
  double _speedTimeRemaining = 0.0;
  static const double _laserDuration = 10.0;
  static const double _speedDuration = 8.0;
  
  // Getters for power meter
  bool get hasLaserTriple => _laserTripleTimer.isRunning();
  bool get hasSpeedBoost => _speedBoostTimer.isRunning();
  double get laserTimeRemaining => _laserTimeRemaining;
  double get speedTimeRemaining => _speedTimeRemaining;

  Player() {
    _explosionTimer = Timer(
      0.2,
      onTick: _createRandomExplosion,
      repeat: true,
      autoStart: false,
    );
    _laserTripleTimer = Timer(
      _laserDuration,
      repeat: false,
      autoStart: false,
    );
    _speedBoostTimer = Timer(
      _speedDuration,
      repeat: false,
      autoStart: false,
    );
    _rapidFireTimer = Timer(
      12.0, // Rapid fire lasts 12 seconds
      repeat: false,
      autoStart: false,
    );
  }

  @override
  Future<void> onLoad() async {
     _color=game.colorList[game.colorIndex];
    animation = await _loadAnimation();
    size = Vector2(80, 80);
    add(
      RectangleHitbox.relative(
        Vector2(0.6, 0.9),
        parentSize: size,
        anchor: Anchor.center,
      ),
    );
    anchor = Anchor.center;
    return super.onLoad();
  }

  @override
  void update(double dt) {
    super.update(dt);

    // Update triple laser timer ALWAYS - even when dead or paused
    // This ensures timer works correctly
    if (_laserTripleTimer.isRunning()) {
      _laserTripleTimer.update(dt);
      _laserTimeRemaining = (_laserTimeRemaining - dt).clamp(0.0, _laserDuration);
      // Check if timer expired
      if (!_laserTripleTimer.isRunning()) {
        _laserTimeRemaining = 0.0;
      }
    } else {
      _laserTimeRemaining = 0.0;
    }
    
    // Update speed boost timer
    if (_speedBoostTimer.isRunning()) {
      _speedBoostTimer.update(dt);
      _speedTimeRemaining = (_speedTimeRemaining - dt).clamp(0.0, _speedDuration);
      if (!_speedBoostTimer.isRunning()) {
        _hasSpeedBoost = false;
        _speedTimeRemaining = 0.0;
      }
    } else {
      _speedTimeRemaining = 0.0;
    }

    if (_playerDead) {
      if (_explosionTimer.isRunning()) {
        _explosionTimer.update(dt);
        _explosionElapsed += dt;

        if (_explosionElapsed >= _explosionDuration) {
          _explosionTimer.stop();
          _fadeOutAndRemove();
        }
      }
      return;
    }

    // Movement logic - safety check for joystick existence
    Vector2 movement = _keyboardMovement;
    try {
      if (game.joystick.isMounted) {
        movement = game.joystick.relativeDelta + _keyboardMovement;
      }
    } catch (e) {
      // Joystick not initialized yet, use keyboard movement only
    }
    final currentSpeed = _hasSpeedBoost ? _baseSpeed * 1.8 : _baseSpeed;
    position += movement * dt * currentSpeed;
    _handleScreenBounds(game.size);

    // Update rapid fire timer
    if (_rapidFireTimer.isRunning()) {
      _rapidFireTimer.update(dt);
      if (!_rapidFireTimer.isRunning()) {
        _rapidFire = false;
      }
    }
    
    // Shooting logic - unified with optimized vector creation
    _previousTime += dt;
    final currentCoolTime = _rapidFire ? _coolTime * 0.5 : _coolTime; // Faster shooting with rapid fire
    if (_isShooting && _previousTime >= currentCoolTime) {
      // Pre-calculate laser position to avoid repeated calculations
      final laserY = position.y - 20;
      final laserX = position.x;
      
      if (_laserTripleTimer.isRunning()) {
        game.audioManager.playSound('laser');
        // Triple laser - convert degrees to radians (pre-calculated constants)
        const angleRadLeft = 0.20943951023931953; // 12 degrees in radians
        const angleRadRight = -0.20943951023931953; // -12 degrees in radians
        game.add(Laser(angle: angleRadLeft, position: Vector2(laserX - 10, laserY)));
        game.add(Laser(position: Vector2(laserX, laserY)));
        game.add(Laser(angle: angleRadRight, position: Vector2(laserX + 10, laserY)));
      } else {
        game.audioManager.playSound('laser');
        // Single laser
        game.add(Laser(position: Vector2(laserX, laserY)));
      }
      _previousTime = 0.0;
    }
  }

  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollision(intersectionPoints, other);
    if ((other is Asteroid || other is FastAsteroid || other is BossAsteroid) && !_playerDead&&activeShield==null) {
      _handleDest();
    } else if (other is Pickup) {
      game.audioManager.playSound('collect');
      other.removeFromParent();
      
      // Enhanced pickup effects
      switch (other.pickUp) {
        case PickupType.laser:
          // Fix: Always reset timer properly - create new timer to ensure it works
          _laserTripleTimer.stop();
          _laserTripleTimer = Timer(
            _laserDuration,
            repeat: false,
            autoStart: false,
          );
          _laserTimeRemaining = _laserDuration;
          _laserTripleTimer.start();
          break;
        case PickupType.bomb:
          game.add(Bomb(position: position.clone()));
          // Removed screen shake for performance
          break;
        case PickupType.shield:
          if(activeShield!=null){
            remove(activeShield!);
          } 
          activeShield=Shield();
          add(activeShield!);
          // Removed screen shake for performance
          break;
        case PickupType.speed:
          _speedBoostTimer.stop();
          _speedTimeRemaining = _speedDuration;
          _speedBoostTimer.start();
          _hasSpeedBoost = true;
          // Visual feedback for speed boost
          add(
            ColorEffect(
              Colors.yellow,
              EffectController(
                duration: 0.15,
                alternate: true,
                curve: Curves.easeOut,
              ),
            ),
          );
          break;
        case PickupType.rapidFire:
          _rapidFireTimer.stop();
          _rapidFireTimer = Timer(
            12.0,
            repeat: false,
            autoStart: false,
          );
          _rapidFireTimer.start();
          _rapidFire = true;
          // Visual feedback
          add(
            ColorEffect(
              Colors.orange,
              EffectController(
                duration: 0.15,
                alternate: true,
                curve: Curves.easeOut,
              ),
            ),
          );
          break;
      }
      
      // Flash effect when collecting pickup
      add(
        ColorEffect(
          Colors.cyan,
          EffectController(
            duration: 0.2,
            alternate: true,
            curve: Curves.easeOut,
          ),
        ),
      );
    }
  }

  void _handleScreenBounds(Vector2 screenSize) {
    final screenWidth = screenSize.x;
    final screenHeight = screenSize.y;

    position.y = clampDouble(position.y, size.y / 2, screenHeight - size.y / 2);

    if (position.x < 0) position.x = screenWidth;
    if (position.x > screenWidth) position.x = 0;
  }

  Future<SpriteAnimation> _loadAnimation() async {
    return SpriteAnimation.spriteList(
      [
        await game.loadSprite('player_${_color}_on0.png'),
        await game.loadSprite('player_${_color}_on1.png'),
      ],
      stepTime: 0.1,
      loop: true,
    );
  }

  void _handleDest() async {
    _playerDead = true;
    _isShooting = false;
    _explosionElapsed = 0;

    animation = SpriteAnimation.spriteList([
      await game.loadSprite('player_blue_off.png'),
    ], stepTime: double.infinity);

    add(
      ColorEffect(
        const Color.fromRGBO(255, 248, 248, 1),
        EffectController(duration: 0.3),
      ),
    );
    
    // Removed screen shake for performance

    _explosionTimer.start();
  }

  void _createRandomExplosion() {
    // Reduced explosion frequency by checking random - only 70% chance to create
    if (_random.nextDouble() > 0.3) {
      final Vector2 vector = Vector2(
        position.x - size.x / 2 + _random.nextDouble() * size.x,
        position.y - size.y / 2 + _random.nextDouble() * size.y,
      );

      final ExplosionType explosion = _random.nextBool()
          ? ExplosionType.smoke
          : ExplosionType.fire;

      final Explosion explosionRender = Explosion(
        position: vector,
        explsionSize: size.x * 0.6, // Reduced size for better performance
        explosion: explosion,
      );

      game.add(explosionRender);
    }
  }

  void _fadeOutAndRemove() {
    add(
      OpacityEffect.fadeOut(
        EffectController(duration: 0.8),
        onComplete: () {
          removeFromParent();
          game.playerDies();
        },
      ),
    );
      
  }

  static void startShooting() { _isShooting = true;}
  static void stopShooting() => _isShooting = false;

  @override
  bool onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    _keyboardMovement.setZero();

    if (keysPressed.contains(LogicalKeyboardKey.arrowLeft)) {
      _keyboardMovement.x = -1;
    } else if (keysPressed.contains(LogicalKeyboardKey.arrowRight)) {
      _keyboardMovement.x = 1;
    }

    if (keysPressed.contains(LogicalKeyboardKey.arrowUp)) {
      _keyboardMovement.y = -1;
    } else if (keysPressed.contains(LogicalKeyboardKey.arrowDown)) {
      _keyboardMovement.y = 1;
    }

    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.space) {
      _isShooting = true;
    }

    if (event is KeyUpEvent && event.logicalKey == LogicalKeyboardKey.space) {
      _isShooting = false;
    }

    return false;
  }
 
}