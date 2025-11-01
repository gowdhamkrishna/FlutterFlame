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
import 'package:game_project/components/laser.dart';
import 'package:game_project/components/pickup.dart';
import 'package:game_project/components/shield.dart';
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
  final double _explosionDuration = 1.0;
  double _explosionElapsed = 0.0;
  Shield? activeShield;
  late String _color;

  Player() {
    _explosionTimer = Timer(
      0.2,
      onTick: _createRandomExplosion,
      repeat: true,
      autoStart: false,
    );
    _laserTripleTimer = Timer(
      10,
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

    // Update triple laser timer always (even when not dead)
    if (_laserTripleTimer.isRunning()) {
      _laserTripleTimer.update(dt);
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
    position += movement * dt * 200;
    _handleScreenBounds(game.size);

    // Shooting logic - unified with optimized vector creation
    _previousTime += dt;
    if (_isShooting && _previousTime >= _coolTime) {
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
    if (other is Asteroid && !_playerDead&&activeShield==null) {
      _handleDest();
    } else if (other is Pickup) {
      game.audioManager.playSound('collect');
      other.removeFromParent();
      
      // Enhanced pickup effects
      switch (other.pickUp) {
        case PickupType.laser:
          _laserTripleTimer.stop(); 
          _laserTripleTimer.start();
          // Visual feedback for laser pickup
          game.addScreenShake(4.0, 0.1);
          break;
        case PickupType.bomb:
          game.add(Bomb(position: position.clone()));
          // Visual feedback for bomb pickup
          game.addScreenShake(5.0, 0.12);
          break;
        case PickupType.shield:
          if(activeShield!=null){
            remove(activeShield!);
          } 
          activeShield=Shield();
          add(activeShield!);
          // Visual feedback for shield pickup
          game.addScreenShake(3.0, 0.1);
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
    
    // Reduced screen shake for better performance
    game.addScreenShake(10.0, 0.25);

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