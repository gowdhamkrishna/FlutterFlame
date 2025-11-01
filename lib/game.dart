import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame/game.dart';
import 'package:flame/flame.dart';
import 'package:flame/input.dart';
import 'package:flutter/material.dart';
import 'package:game_project/components/asteriod.dart';
import 'package:game_project/components/audioManager.dart';
import 'package:game_project/components/bomb.dart';
import 'package:game_project/components/explosion.dart';
import 'package:game_project/components/laser.dart';
import 'package:game_project/components/pickup.dart';
import 'package:game_project/components/player.dart';
import 'package:game_project/components/shield.dart';
import 'package:game_project/components/shootButton.dart';
import 'package:game_project/components/star.dart';

class Mygame extends FlameGame
    with HasKeyboardHandlerComponents, HasCollisionDetection {
  late Player player;
  late JoystickComponent joystick;
  late Asteroid asteriod;
  late SpawnComponent _asteroidSpawner;
  late SpawnComponent _pickupSpawner;
  late Shootbutton _button;
  int _score = 0;
  int _combo = 0;
  double _comboTimer = 0.0;
  static const double _comboTimeout = 2.0; // Combo expires after 2 seconds
  late TextComponent _displayText;
  TextComponent? _comboText; // Changed from late to nullable to fix initialization
  final List colorList=["blue","red","green","purple"];
  int colorIndex=0;
  late final AudioManager audioManager;
  
  // Screen shake effect
  Vector2 _shakeOffset = Vector2.zero();
  double _shakeAmount = 0.0;
  double _shakeDuration = 0.0;

  set selectedPlayerIndex(int selectedPlayerIndex) {}

  @override
  FutureOr<void> onLoad() async {
    audioManager=AudioManager();
    await add(audioManager);
    Flame.device.fullScreen();
    Flame.device.setPortrait();
    _createStars();
    
    // Performance optimizations for TV
    // Camera is already optimized by default in Flame

    return super.onLoad();
  }
  
  @override
  void update(double dt) {
    super.update(dt);
    
    // Update combo timer (only if combo is active)
    if (_combo > 0) {
      _comboTimer -= dt;
      if (_comboTimer <= 0) {
        _resetCombo();
      }
    }
    
    // Update screen shake (optimized - only when active)
    if (_shakeDuration > 0) {
      _shakeDuration -= dt;
      if (_shakeDuration <= 0) {
        _shakeOffset.setZero();
        camera.viewfinder.position = Vector2.zero();
      } else {
        // Optimized shake calculation - reduce random calls
        _shakeAmount *= 0.95; // Decay shake
        if (_shakeAmount > 0.1) { // Only update if shake is significant
          final random = Random();
          _shakeOffset.x = (random.nextDouble() - 0.5) * _shakeAmount;
          _shakeOffset.y = (random.nextDouble() - 0.5) * _shakeAmount;
          camera.viewfinder.position = _shakeOffset;
        } else {
          _shakeOffset.setZero();
          camera.viewfinder.position = Vector2.zero();
          _shakeDuration = 0;
        }
      }
    }
  }
  
  void addScreenShake(double amount, double duration) {
    // Only add shake if larger than existing shake (prevents overlapping weak shakes)
    if (amount > _shakeAmount) {
      _shakeAmount = amount;
      _shakeDuration = duration;
    }
  }
  
  void _resetCombo() {
    _combo = 0;
    if (_comboText != null) {
      _comboText!.removeFromParent();
      _comboText = null;
    }
  }

  void startGame() async {
    // Ensure engine is running
    if (paused) {
      resumeEngine();
    }
    
    // Clean up any existing game components before starting
    _cleanupGameComponents();
    
    // debugMode=true;
    await _createJoystick();
    _createScoreDisplay();
    _createPlayer();
    _createAstriod();
    _createAsteroidSpawner();
    _createPickupSpawner();
    _addButton();
  }
  
  void _cleanupGameComponents() {
    // Collect components to remove to avoid modification during iteration
    final componentsToRemove = <Component>[];
    
    // Collect all game-related components except stars and audio manager
    for (final component in children) {
      if (component is! Star && 
          component is! AudioManager) {
        componentsToRemove.add(component);
      }
    }
    
    // Remove collected components
    for (final component in componentsToRemove) {
      try {
        remove(component);
      } catch (e) {
        // Component might already be removed, ignore
      }
    }
    
    // Reset component references to avoid stale references
    // These will be recreated in startGame()
  }
  
  void resetToTitle() {
    // Clean up all game components
    _cleanupGameComponents();
    
    // Reset score
    _score = 0;
    
    // Ensure engine is running (needed for title screen animations)
    if (paused) {
      resumeEngine();
    }
  }

  Future<void> _createJoystick() async {
    joystick = JoystickComponent(
      priority: 1,
      knob: SpriteComponent(
        sprite: await loadSprite('joystick_knob.png'),
        size: Vector2.all(50),
      ),
      background: SpriteComponent(
        sprite: await loadSprite('joystick_background.png'),
        size: Vector2.all(100),
      ),
      position: Vector2(size.x * 0.1, size.y * 0.8),
    );
    add(joystick);
  }

  void _createPlayer() {
    player = Player()
      ..anchor = Anchor.center
      ..position = Vector2(size.x / 2, size.y * 0.8);
    add(player);
  }

  void _createAstriod() {
    asteriod = Asteroid(position: Vector2(size.x / 2, 0));
    add(asteriod);
  }

  void _createAsteroidSpawner() {
    _asteroidSpawner = SpawnComponent.periodRange(
      factory: (amount) => Asteroid(
        position: Vector2(
          20 + Random().nextDouble() * size.x,
          -Random().nextDouble() * 200,
        ),
      ),
      selfPositioning: true,
      minPeriod: 1.2, // Slightly slower spawn rate for better performance
      maxPeriod: 2.5, // Increased max period to reduce asteroid count
    );

    add(_asteroidSpawner);
  }

  void _createPickupSpawner() {
    _pickupSpawner = SpawnComponent.periodRange(
      factory: (amount) => Pickup(
        position: Vector2(
          20 + Random().nextDouble() * size.x,
          -Random().nextDouble() * 200,
        ), pickUp: PickupType.values[Random().nextInt(PickupType.values.length)],
      ),
      selfPositioning: true,
      minPeriod: 1.5, // Increased for better performance
      maxPeriod: 6, // Increased max period
    );

    add(_pickupSpawner);
  }


  void _addButton() {
    _button = Shootbutton();
    add(_button);
  }

  void _createScoreDisplay() {
    _score = 0;
    _displayText = TextComponent(
      size: Vector2(size.x * 0.2, size.y * 0.2),
      text: _score.toString(),
      position: Vector2(size.x*0.5,30),
      textRenderer: TextPaint(
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 48,
          shadows: [
            Shadow(
              color: const Color.fromARGB(115, 0, 0, 0),
              blurRadius: 0.3,
              offset: Offset(2, 2),
            ),
          ],
        ),
      ),
    );
    add(_displayText);
  }
  void updateScore(int amount) {
    // Combo system - increase combo for consecutive kills
    _combo++;
    _comboTimer = _comboTimeout;
    
    // Calculate score with combo multiplier
    final baseScore = amount;
    final comboMultiplier = _combo > 1 ? 1 + (_combo - 1) * 0.1 : 1.0;
    final finalScore = (baseScore * comboMultiplier).round();
    _score += finalScore;
    
    _displayText.text = _score.toString();
    
    // Simplified score animation for better performance
    final ScaleEffect effect = ScaleEffect.to(
      Vector2.all(1.25), // Reduced from 1.3
      EffectController(
        duration: 0.25, // Reduced duration
        alternate: true,
        curve: Curves.easeOut // Changed from bounceIn for better performance
      )
    );
    _displayText.add(effect);
    
    // Show combo indicator only for significant combos (reduces text creation overhead)
    if (_combo > 2) { // Changed from > 1 to > 2
      _showComboIndicator();
    }
  }
  
  void _showComboIndicator() {
    // Remove existing combo text if it exists
    if (_comboText != null && _comboText!.isMounted) {
      _comboText!.removeFromParent();
    }
    
    // Only show combo for combos > 1 (performance optimization)
    if (_combo <= 1) return;
    
    // Create combo text
    _comboText = TextComponent(
      text: 'COMBO x$_combo!',
      position: Vector2(size.x * 0.5, 80),
      textRenderer: TextPaint(
        style: TextStyle(
          color: Colors.yellow,
          fontWeight: FontWeight.bold,
          fontSize: 28, // Reduced from 32 for better performance
          shadows: [
            Shadow(
              color: Colors.orange,
              blurRadius: 8, // Reduced blur for performance
              offset: Offset(2, 2),
            ),
          ],
        ),
      ),
      anchor: Anchor.topCenter,
    );
    
    add(_comboText!);
    
    // Simplified animation for better performance
    // TextComponent doesn't support OpacityEffect, so we use scale effects only
    _comboText!.add(
      SequenceEffect([
        ScaleEffect.to(
          Vector2.all(1.3), // Reduced from 1.5
          EffectController(duration: 0.15, curve: Curves.easeOut),
        ),
        ScaleEffect.to(
          Vector2.all(1.0),
          EffectController(
            duration: 0.4,
            curve: Curves.easeIn,
          ),
        ),
      ]),
    );
    
    // Remove combo text after animation using Timer (since TextComponent doesn't support OpacityEffect)
    Future.delayed(const Duration(milliseconds: 600), () {
      if (_comboText != null && _comboText!.isMounted) {
        _comboText!.removeFromParent();
        _comboText = null;
      }
    });
  }
  void _createStars(){
    // Further optimized star count for better performance
    // Reduced from 15 to 12 for smoother gameplay
    for (var i = 0; i < 12; i++) {
      add(Star()..priority=-10);
    }
  }
   void playerDies(){
    // Reset combo on player death
    _resetCombo();
    // Reset screen shake
    _shakeOffset.setZero();
    _shakeDuration = 0.0;
    camera.viewfinder.position = Vector2.zero();
    
    overlays.add('gameOver');
    pauseEngine();
  }
void restartGame() {
  // Collect all components to remove to avoid modification during iteration
  final componentsToRemove = <Component>[];
  
  // Collect all game objects to remove (asteroids, pickups, player, lasers, bombs, shields, explosions)
  for (final component in children) {
    if (component is Asteroid || 
        component is Pickup || 
        component is Player ||
        component is Laser ||
        component is Bomb ||
        component is Shield ||
        component is Explosion) {
      componentsToRemove.add(component);
    }
  }
  
  // Remove collected components
  for (final component in componentsToRemove) {
    try {
      remove(component);
    } catch (e) {
      // Component might already be removed, ignore
    }
  }
  
  // Reset game state
  _score = 0;
  _combo = 0;
  _comboTimer = 0.0;
  _displayText.text = '0';
  _shakeOffset.setZero();
  _shakeDuration = 0.0;
  camera.viewfinder.position = Vector2.zero();
  
  // Remove combo text if exists
  if (_comboText != null) {
    _comboText!.removeFromParent();
    _comboText = null;
  }
  
  // Create new player
  _createPlayer();
  
  // Resume engine if paused
  if (paused) {
    resumeEngine();
  }
}



}
