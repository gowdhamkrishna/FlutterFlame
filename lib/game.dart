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
import 'package:game_project/components/boss_asteroid.dart';
import 'package:game_project/components/fast_asteroid.dart';
// Removed wave announcement import
import 'package:game_project/components/power_meter.dart';
// Removed heavy visual components for performance

class Mygame extends FlameGame
    with HasKeyboardHandlerComponents, HasCollisionDetection {
  late Player player;
  late JoystickComponent joystick;
  SpawnComponent? _asteroidSpawner;
  SpawnComponent? _pickupSpawner;
  late Shootbutton _button;
  Timer? _bossSpawnTimer;
  int _score = 0;
  int _combo = 0;
  double _comboTimer = 0.0;
  static const double _comboTimeout = 2.0; // Combo expires after 2 seconds
  late TextComponent _displayText;
  TextComponent? _comboText; // Changed from late to nullable to fix initialization
  TextComponent? _streakText;
  TextComponent? _milestoneText;
  Future<void>? _comboRemoveFuture; // Future for combo removal tracking
  int _currentComboId = 0; // Unique ID for each combo to prevent stale removals
  
  // Progressive difficulty system (time-based, no waves)
  double _gameTime = 0.0;
  double _baseAsteroidPeriod = 0.8;
  double _baseMaxPeriod = 1.5;
  
  int _lastMultiKillCount = 0;
  int _totalKills = 0;
  int _bestTotalKills = 0; // Track best total kills across sessions
  
  // Kill streak system
  int _killStreak = 0;
  int _bestStreak = 0;
  double _streakTimer = 0.0;
  static const double _streakTimeout = 3.0;
  
  // High score tracking
  int _highScore = 0;
  int _bestWave = 0;
  
  final List colorList=["blue","red","green","purple"];
  int colorIndex=0;
  late final AudioManager audioManager;
  
  // Screen shake effect
  Vector2 _shakeOffset = Vector2.zero();
  double _shakeAmount = 0.0;
  double _shakeDuration = 0.0;

  set selectedPlayerIndex(int selectedPlayerIndex) {}
  
  // Getter for score (for UI access)
  int getScore() => _score;
  
  // Getter for stats
  int getKillStreak() => _killStreak;
  int getBestStreak() => _bestStreak;
  int getWaveNumber() => 1; // Removed waves, return 1 for compatibility
  int getCombo() => _combo;
  int getHighScore() => _highScore;
  int getBestWave() => _bestWave;
  int getTotalKills() => _totalKills;
  int getBestTotalKills() => _bestTotalKills;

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
    
    // Update boss spawn timer
    _bossSpawnTimer?.update(dt);
    
    // Update game time for progressive difficulty
    _gameTime += dt;
    
    // Update combo timer (only if combo is active)
    if (_combo > 0) {
      _comboTimer -= dt;
      if (_comboTimer <= 0) {
        _resetCombo();
      }
    }
    
    // Update kill streak timer
    if (_killStreak > 0) {
      _streakTimer -= dt;
      if (_streakTimer <= 0) {
        _resetKillStreak();
      }
    }
    
    // Progressive difficulty - adjust spawn rates based on time and score
    _updateProgressiveDifficulty();
    
    // Removed screen shake update for performance
  }
  
  void _updateProgressiveDifficulty() {
    // Progressive difficulty based on time and score - no waves
    if (_asteroidSpawner == null) return; // Don't update if spawner not initialized
    
    final timeMultiplier = (_gameTime / 20).clamp(0, 10).toInt();
    final scoreMultiplier = (_score / 500).clamp(0, 5).toInt();
    final difficultyLevel = (timeMultiplier + scoreMultiplier).clamp(0, 15);
    
    // Gradually increase spawn rate as game progresses
    final newMinPeriod = (0.8 - (difficultyLevel * 0.03)).clamp(0.3, 0.8);
    final newMaxPeriod = (1.5 - (difficultyLevel * 0.04)).clamp(0.6, 1.5);
    
    // Update spawn rates smoothly
    _asteroidSpawner!.minPeriod = newMinPeriod;
    _asteroidSpawner!.maxPeriod = newMaxPeriod;
  }
  
  void _resetKillStreak() {
    if (_killStreak > _bestStreak) {
      _bestStreak = _killStreak;
    }
    _killStreak = 0;
    _lastMultiKillCount = 0;
    if (_streakText != null && _streakText!.isMounted) {
      _streakText!.removeFromParent();
      _streakText = null;
    }
  }
  
  // Removed multi-kill check for performance
  
  void addScreenShake(double amount, double duration) {
    // Disabled screen shake for performance on low-end devices
  }
  
  void _resetCombo() {
    _combo = 0;
    // Cancel any pending removal future
    _comboRemoveFuture = null;
    // Remove combo text immediately
    if (_comboText != null) {
      if (_comboText!.isMounted) {
        _comboText!.removeFromParent();
      }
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
    _createAsteroidSpawner();
    // Spawn initial asteroids immediately for better engagement
    _spawnInitialAsteroids();
    _createPickupSpawner();
    _createBossSpawner();
    _addButton();
    // Removed power meter and wave progress for performance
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

  void _spawnInitialAsteroids() {
    // Spawn more asteroids immediately for instant action
    final random = Random();
    for (var i = 0; i < 5; i++) {
      final position = Vector2(
        20 + random.nextDouble() * (this.size.x - 40),
        30 + i * 70, // Closer together for faster action
      );
      final asteroidSize = 50.0 + random.nextDouble() * 50.0;
      
      // Mix of regular and fast asteroids
      if (i == 2 && random.nextDouble() > 0.5) {
        add(FastAsteroid(position: position, size: asteroidSize * 0.8));
      } else {
        add(Asteroid(position: position, size: asteroidSize));
      }
    }
  }

  void _createAsteroidSpawner() {
    _asteroidSpawner = SpawnComponent.periodRange(
      factory: (amount) {
        // More variety: Different asteroid types for fun
        final random = Random();
        final sizeVariation = random.nextDouble();
        final asteroidSize = sizeVariation > 0.8 ? 120.0 : (sizeVariation > 0.5 ? 90.0 : 60.0);
        
        final position = Vector2(
          20 + random.nextDouble() * (size.x - 40),
          -30 - random.nextDouble() * 50,
        );
        
        // 20% chance for fast asteroid for variety
        if (random.nextDouble() > 0.8) {
          return FastAsteroid(
            position: position,
            size: asteroidSize * 0.8, // Slightly smaller fast asteroids
          );
        }
        
        return Asteroid(
          position: position,
          size: asteroidSize,
        );
      },
      selfPositioning: true,
      minPeriod: 0.4, // Fast spawn for constant action
      maxPeriod: 1.2, // Quick variation
    );

    add(_asteroidSpawner!);
  }

  void _createPickupSpawner() {
    _pickupSpawner = SpawnComponent.periodRange(
      factory: (amount) {
        final random = Random();
        // More fun: Better pickups more often, especially laser and speed
        PickupType pickupType;
        final roll = random.nextDouble();
        
        // Higher chance for fun pickups (laser, speed, rapid fire)
        if (roll > 0.75) {
          pickupType = PickupType.laser; // 25% chance for laser
        } else if (roll > 0.5) {
          pickupType = PickupType.speed; // 25% chance for speed
        } else if (roll > 0.3) {
          pickupType = PickupType.rapidFire; // 20% chance for rapid fire
        } else if (roll > 0.15) {
          pickupType = PickupType.shield; // 15% chance for shield
        } else {
          pickupType = PickupType.bomb; // 15% chance for bomb
        }
        
        return Pickup(
          position: Vector2(
            20 + random.nextDouble() * (size.x - 40),
            -random.nextDouble() * 100,
          ),
          pickUp: pickupType,
        );
      },
      selfPositioning: true,
      minPeriod: 0.8, // Much more frequent pickups for fun
      maxPeriod: 2.5, // Faster spawn for more action
    );

    add(_pickupSpawner!);
  }
  
  void _createBossSpawner() {
    _bossSpawnTimer = Timer(
      20.0, // Spawn boss every 20 seconds for more action
      repeat: true,
      onTick: _spawnBoss,
    );
    _bossSpawnTimer!.start();
  }
  
  void _spawnBoss() {
    final random = Random();
    final boss = BossAsteroid(
      position: Vector2(
        size.x / 2 + (random.nextDouble() - 0.5) * size.x * 0.6,
        -50,
      ),
    );
    add(boss);
    
    // Removed boss health bar for performance
    // Show warning before boss appears
    _showBossWarning();
  }
  
  void _showBossWarning() {
    final warningText = TextComponent(
      text: '⚠ BOSS INCOMING ⚠',
      position: Vector2(size.x * 0.5, size.y * 0.3),
      textRenderer: TextPaint(
        style: TextStyle(
          color: Colors.red,
          fontWeight: FontWeight.w900,
          fontSize: 32,
          letterSpacing: 2.0,
          shadows: [
            Shadow(
              color: Colors.orange.withValues(alpha: 0.9),
              blurRadius: 15,
              offset: const Offset(0, 0),
            ),
            Shadow(
              color: Colors.black.withValues(alpha: 0.9),
              blurRadius: 10,
              offset: const Offset(2, 2),
            ),
          ],
        ),
      ),
      anchor: Anchor.center,
    );
    
    add(warningText);
    // Removed screen shake for performance
    
    warningText.add(
      SequenceEffect([
        ScaleEffect.to(
          Vector2.all(1.3),
          EffectController(duration: 0.2, curve: Curves.easeOut),
        ),
        ScaleEffect.to(
          Vector2.all(1.0),
          EffectController(duration: 0.2, curve: Curves.easeIn),
        ),
      ]),
    );
    
    // Manual fade out using timer instead of OpacityEffect
    Future.delayed(const Duration(milliseconds: 500), () {
      if (warningText.isMounted) {
        warningText.add(
          ScaleEffect.to(
            Vector2.all(0.8),
            EffectController(duration: 0.5, curve: Curves.easeIn),
            onComplete: () {
              if (warningText.isMounted) {
                warningText.removeFromParent();
              }
            },
          ),
        );
      }
    });
  }
  
  // Removed wave announcements
  
  void _createPowerMeter() {
    // Removed for performance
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
  void updateScore(int amount, {Vector2? killPosition, bool isBoss = false}) {
    // Track total kills for fun stats
    _totalKills++;
    
    // Kill streak system
    _killStreak++;
    _streakTimer = _streakTimeout;
    if (_killStreak > _bestStreak) {
      _bestStreak = _killStreak;
    }
    
    // Combo system - increase combo for consecutive kills
    _combo++;
    _comboTimer = _comboTimeout;
    
    _lastMultiKillCount++;
    
    // Calculate score with fun multipliers (no wave multiplier)
    final baseScore = isBoss ? amount * 15 : amount; // Increased boss reward
    final comboMultiplier = _combo > 1 ? 1 + (_combo - 1) * 0.2 : 1.0; // Better combo bonus
    final streakMultiplier = _killStreak > 3 ? 1 + ((_killStreak - 3) * 0.1) : 1.0; // Better streak
    final timeBonus = 1 + (_gameTime / 60) * 0.1; // Time-based bonus
    final totalMultiplier = comboMultiplier * streakMultiplier * timeBonus;
    final finalScore = (baseScore * totalMultiplier).round();
    _score += finalScore;
    
    _displayText.text = _score.toString();
    
    // Removed floating scores and animations for performance
    
    // Removed combo/streak/milestone indicators for performance
  }
  
  void _showKillStreakIndicator() {
    // Removed for performance
    return;
    // Remove existing streak text
    if (_streakText != null && _streakText!.isMounted) {
      _streakText!.removeFromParent();
    }
    
    // Create streak text
    _streakText = TextComponent(
      text: 'KILL STREAK: $_killStreak!',
      position: Vector2(size.x * 0.5, 120),
      textRenderer: TextPaint(
        style: TextStyle(
          color: Colors.red,
          fontWeight: FontWeight.bold,
          fontSize: 24,
          shadows: [
            Shadow(
              color: Colors.orange,
              blurRadius: 8,
              offset: Offset(2, 2),
            ),
          ],
        ),
      ),
      anchor: Anchor.topCenter,
    );
    
    add(_streakText!);
    
    // Animate streak text
    _streakText!.add(
      SequenceEffect([
        ScaleEffect.to(
          Vector2.all(1.4),
          EffectController(duration: 0.2, curve: Curves.easeOut),
        ),
        ScaleEffect.to(
          Vector2.all(1.0),
          EffectController(duration: 0.2, curve: Curves.easeIn),
        ),
      ]),
    );
    
    // Auto-remove after 1 second
    Future.delayed(const Duration(milliseconds: 1000), () {
      if (_streakText != null && _streakText!.isMounted) {
        _streakText!.removeFromParent();
        _streakText = null;
      }
    });
  }
  
  void _showMilestone(int milestone) {
    // Removed for performance
    return;
    // Remove existing milestone text
    if (_milestoneText != null && _milestoneText!.isMounted) {
      _milestoneText!.removeFromParent();
    }
    
    // Create more engaging milestone text with better messaging
    final milestoneValue = milestone ~/ 1000;
    String milestoneMessage;
    if (milestoneValue >= 10) {
      milestoneMessage = 'LEGENDARY! ${milestoneValue}K POINTS!';
    } else if (milestoneValue >= 5) {
      milestoneMessage = 'INCREDIBLE! ${milestoneValue}K POINTS!';
    } else {
      milestoneMessage = '${milestoneValue}K MILESTONE ACHIEVED!';
    }
    
    _milestoneText = TextComponent(
      text: milestoneMessage,
      position: Vector2(size.x * 0.5, size.y * 0.3), // Better positioning
      textRenderer: TextPaint(
        style: TextStyle(
          color: Color(0xFFFFD700), // Gold color
          fontWeight: FontWeight.w900, // Heavier weight
          fontSize: 44, // Larger for impact
          letterSpacing: 3.0, // Better spacing
          shadows: [
            // Multi-layer glow effect
            Shadow(
              color: Color(0xFFFFD700).withValues(alpha: 0.9),
              blurRadius: 25,
              offset: Offset(0, 0),
            ),
            Shadow(
              color: Color(0xFFFF6600).withValues(alpha: 0.8),
              blurRadius: 20,
              offset: Offset(2, 2),
            ),
            Shadow(
              color: Color(0xFFFF0000).withValues(alpha: 0.6),
              blurRadius: 15,
              offset: Offset(4, 4),
            ),
            Shadow(
              color: Colors.black.withValues(alpha: 0.9),
              blurRadius: 10,
              offset: Offset(5, 5),
            ),
          ],
        ),
      ),
      anchor: Anchor.center,
    );
    
    add(_milestoneText!);
    
    // Bigger celebration effect for milestones
    addScreenShake(15.0, 0.4);
    
    // More dynamic and engaging animation
    _milestoneText!.add(
      SequenceEffect([
        // Massive entrance
        ScaleEffect.to(
          Vector2.all(0.0),
          EffectController(duration: 0.0), // Instant
        ),
        ScaleEffect.to(
          Vector2.all(2.5),
          EffectController(duration: 0.25, curve: Curves.easeOut),
        ),
        // Rotation shake
        RotateEffect.to(
          0.15,
          EffectController(duration: 0.1, curve: Curves.easeInOut),
        ),
        RotateEffect.to(
          -0.15,
          EffectController(duration: 0.1, curve: Curves.easeInOut),
        ),
        RotateEffect.to(
          0.1,
          EffectController(duration: 0.1, curve: Curves.easeInOut),
        ),
        RotateEffect.to(
          -0.1,
          EffectController(duration: 0.1, curve: Curves.easeInOut),
        ),
        RotateEffect.to(
          0,
          EffectController(duration: 0.15, curve: Curves.easeInOut),
        ),
        // Settle with bounce
        ScaleEffect.to(
          Vector2.all(1.15),
          EffectController(duration: 0.2, curve: Curves.easeOut),
        ),
        ScaleEffect.to(
          Vector2.all(1.05),
          EffectController(duration: 0.15, curve: Curves.easeIn),
        ),
        // Pulse for visibility
        ScaleEffect.to(
          Vector2.all(1.1),
          EffectController(duration: 0.2, curve: Curves.easeInOut),
        ),
        ScaleEffect.to(
          Vector2.all(1.05),
          EffectController(duration: 0.2, curve: Curves.easeInOut),
        ),
      ]),
    );
    
    // Keep visible longer for better engagement (3 seconds)
    Future.delayed(const Duration(milliseconds: 2800), () {
      if (_milestoneText != null && _milestoneText!.isMounted) {
        // Fade out with scale - applying effects separately for parallel execution
        _milestoneText!.add(
          SequenceEffect([
            ScaleEffect.to(
              Vector2.all(1.2),
              EffectController(duration: 0.15, curve: Curves.easeOut),
            ),
            ScaleEffect.to(
              Vector2.all(0.8),
              EffectController(duration: 0.3, curve: Curves.easeIn),
            ),
          ]),
        );
        Future.delayed(const Duration(milliseconds: 300), () {
          if (_milestoneText != null && _milestoneText!.isMounted) {
            _milestoneText!.removeFromParent();
            _milestoneText = null;
          }
        });
      }
    });
  }
  
  void _showComboIndicator() {
    // Removed for performance
    return;
    // Increment combo ID to invalidate any pending removals
    _currentComboId++;
    final thisComboId = _currentComboId;
    
    // Cancel any pending removal future
    _comboRemoveFuture = null;
    
    // Aggressively remove existing combo text if it exists
    if (_comboText != null) {
      final oldCombo = _comboText;
      _comboText = null; // Null immediately to prevent reuse
      
      // Remove from parent if mounted
      if (oldCombo!.isMounted) {
        try {
          oldCombo.removeFromParent();
        } catch (e) {
          // Ignore errors if already removed
        }
      }
    }
    
    // Also search and remove any orphaned combo text components (safety check)
    final componentsToRemove = <Component>[];
    for (final component in children) {
      if (component is TextComponent && 
          component.position.y >= 80 && 
          component.position.y <= 90 &&
          component.text.contains('×')) {
        componentsToRemove.add(component);
      }
    }
    for (final component in componentsToRemove) {
      try {
        if (component.isMounted) {
          component.removeFromParent();
        }
      } catch (e) {
        // Ignore errors
      }
    }
    
    // Only show combo for combos >= 2 (better engagement)
    if (_combo < 2) return;
    
    // Simple, clean color based on combo level
    Color comboColor;
    double fontSize;
    if (_combo >= 10) {
      comboColor = Color(0xFFFFD700); // Gold
      fontSize = 26;
    } else if (_combo >= 7) {
      comboColor = Color(0xFFFFA500); // Orange
      fontSize = 24;
    } else if (_combo >= 4) {
      comboColor = Color(0xFF00CCFF); // Cyan
      fontSize = 22;
    } else {
      comboColor = Color(0xFF00FF88); // Bright green
      fontSize = 20;
    }
    
    // Position combo text below score
    final yPosition = 85.0;
    
    // Simple, clean combo text
    final comboLabel = '$_combo×';
    
    // Create lightweight combo text
    _comboText = TextComponent(
      text: comboLabel,
      position: Vector2(size.x * 0.5, yPosition),
      textRenderer: TextPaint(
        style: TextStyle(
          color: comboColor,
          fontWeight: FontWeight.w700,
          fontSize: fontSize,
          letterSpacing: 1.5,
          shadows: [
            // Single clean shadow for readability
            Shadow(
              color: Colors.black.withValues(alpha: 0.7),
              blurRadius: 4,
              offset: Offset(1, 1),
            ),
          ],
        ),
      ),
      anchor: Anchor.topCenter,
    );
    
    add(_comboText!);
    
    // Simple, quick animation - pop in and settle
    _comboText!.add(
      SequenceEffect([
        ScaleEffect.to(
          Vector2.all(0.5),
          EffectController(duration: 0.0), // Instant start
        ),
        ScaleEffect.to(
          Vector2.all(1.15),
          EffectController(duration: 0.15, curve: Curves.easeOut),
        ),
        ScaleEffect.to(
          Vector2.all(1.0),
          EffectController(duration: 0.1, curve: Curves.easeIn),
        ),
      ]),
    );
    
    // Light screen shake for high combos only
    if (_combo >= 10) {
      addScreenShake(8.0, 0.2);
    } else if (_combo >= 7) {
      addScreenShake(4.0, 0.15);
    }
    
    // Auto-remove after shorter time for better flow
    _comboRemoveFuture = Future.delayed(const Duration(milliseconds: 800), () {
      // Check if this combo is still the current one (not replaced)
      if (thisComboId != _currentComboId) return;
      
      // Check if combo text still exists and is still the current one
      if (_comboText != null && _comboText!.isMounted && thisComboId == _currentComboId) {
        // Simple scale out before removing
        _comboText!.add(
          ScaleEffect.to(
            Vector2.all(0.7),
            EffectController(duration: 0.2, curve: Curves.easeIn),
          ),
        );
        Future.delayed(const Duration(milliseconds: 200), () {
          // Double-check this is still the current combo
          if (thisComboId != _currentComboId) return;
          
          if (_comboText != null && _comboText!.isMounted && thisComboId == _currentComboId) {
            _comboText!.removeFromParent();
            // Only null if this is still the current combo
            if (thisComboId == _currentComboId) {
              _comboText = null;
            }
          }
        });
      }
    });
  }
  void _createStars(){
    // Reduced star count for low-end devices
    for (var i = 0; i < 8; i++) {
      add(Star()..priority=-10);
    }
  }
   void playerDies(){
    // Update high score and best total kills
    if (_score > _highScore) {
      _highScore = _score;
    }
    if (_totalKills > _bestTotalKills) {
      _bestTotalKills = _totalKills;
    }
    // Removed wave tracking
    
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
  
  // Collect all game objects to remove (asteroids, pickups, player, lasers, bombs, shields, explosions, bosses)
  for (final component in children) {
    if (component is Asteroid || 
        component is FastAsteroid ||
        component is Pickup || 
        component is Player ||
        component is Laser ||
        component is Bomb ||
        component is Shield ||
        component is Explosion ||
        component is BossAsteroid) {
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
  _killStreak = 0;
  _streakTimer = 0.0;
  _totalKills = 0;
  _gameTime = 0.0;
  _lastMultiKillCount = 0;
  
  // Removed boss health bar and wave progress cleanup
  _displayText.text = '0';
  _shakeOffset.setZero();
  _shakeDuration = 0.0;
  camera.viewfinder.position = Vector2.zero();
  
  // Remove all text indicators
  if (_comboText != null && _comboText!.isMounted) {
    _comboText!.removeFromParent();
    _comboText = null;
  }
  if (_streakText != null && _streakText!.isMounted) {
    _streakText!.removeFromParent();
    _streakText = null;
  }
  if (_milestoneText != null && _milestoneText!.isMounted) {
    _milestoneText!.removeFromParent();
    _milestoneText = null;
  }
  
  // Reset spawn rates
  _baseAsteroidPeriod = 0.8;
  _baseMaxPeriod = 1.5;
  
  // Reset boss spawn timer
  _bossSpawnTimer?.stop();
  _bossSpawnTimer?.start();
  
  // Create new player
  _createPlayer();
  
  // Resume engine if paused
  if (paused) {
    resumeEngine();
  }
  
  // Removed wave announcement
}



}
