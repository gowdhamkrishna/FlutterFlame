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
  late TextComponent _displayText;
  final List colorList=["blue","red","green","purple"];
  int colorIndex=0;
  late final AudioManager audioManager;

  set selectedPlayerIndex(int selectedPlayerIndex) {}

  @override
  FutureOr<void> onLoad() async {
    audioManager=AudioManager();
    await add(audioManager);
    Flame.device.fullScreen();
    Flame.device.setPortrait();
    _createStars();
  

    return super.onLoad();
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
      minPeriod: 1,
      maxPeriod: 2,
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
      minPeriod: 1,
      maxPeriod: 5,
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
  void updateScore(int amount){_score+=amount;_displayText.text = _score.toString();
  final ScaleEffect effect=ScaleEffect.to(Vector2.all(1.2), EffectController(
    duration: 0.3,
    alternate: true,
    curve: Curves.bounceIn
  ));
  _displayText.add(effect);
  }
  void _createStars(){
    for (var i = 0; i < 20; i++) {
      add(Star()..priority=-10);
    }
  }
   void playerDies(){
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
  
  // Reset score
  _score = 0;
  _displayText.text = '0';
  
  // Create new player
  _createPlayer();
  
  // Resume engine if paused
  if (paused) {
    resumeEngine();
  }
}



}
