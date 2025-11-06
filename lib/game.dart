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
import 'package:game_project/components/wave_announcement.dart';
import 'package:game_project/components/power_meter.dart';
import 'package:game_project/components/floating_score.dart';
import 'package:game_project/components/multi_kill_announcement.dart';
import 'package:game_project/components/boss_health_bar.dart';

class Mygame extends FlameGame
    with HasKeyboardHandlerComponents, HasCollisionDetection {
  late Player player;
  late JoystickComponent joystick;
  late SpawnComponent _asteroidSpawner;
  late SpawnComponent _pickupSpawner;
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
  
  // Progressive difficulty system
  int _killsThisWave = 0;
  int _killsForNextWave = 5; // Progressive wave requirements
  int _waveNumber = 1;
  double _gameTime = 0.0;
  double _baseAsteroidPeriod = 1.2;
  double _baseMaxPeriod = 2.5;
  
  // Wave progress tracking
  TextComponent? _waveProgressText;
  BossHealthBar? _bossHealthBar;
  int _lastMultiKillCount = 0;
  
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
  int getWaveNumber() => _waveNumber;
  int getCombo() => _combo;
  int getHighScore() => _highScore;
  int getBestWave() => _bestWave;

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
    
    // Progressive difficulty - adjust spawn rates based on score and time
    _updateProgressiveDifficulty();
    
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
  
  void _updateProgressiveDifficulty() {
    // Calculate difficulty multiplier based on score and time
    final scoreDifficulty = (_score / 100).clamp(0, 10).toInt();
    final timeDifficulty = (_gameTime / 30).clamp(0, 5).toInt();
    final difficultyLevel = (scoreDifficulty + timeDifficulty).clamp(1, 15);
    
    // Progressive wave system - each wave requires more kills
    if (_killsThisWave >= _killsForNextWave) {
      _killsThisWave = 0;
      _waveNumber++;
      _killsForNextWave = 5 + (_waveNumber - 1) * 2; // Increase requirement
      _showWaveAnnouncement();
      _showWaveBonus();
      
      // Increase difficulty by adjusting spawn rates
      _asteroidSpawner.minPeriod = (0.5 - (_waveNumber * 0.02)).clamp(0.2, 0.5);
      _asteroidSpawner.maxPeriod = (1.5 - (_waveNumber * 0.03)).clamp(0.8, 1.5);
    }
    
    // Update wave progress indicator
    _updateWaveProgress();
  }
  
  void _updateWaveProgress() {
    final progress = _killsThisWave / _killsForNextWave;
    final progressPercent = (progress * 100).toInt();
    
    if (_waveProgressText != null && _waveProgressText!.isMounted) {
      _waveProgressText!.text = 'Wave $_waveNumber: $progressPercent%';
    }
  }
  
  void _showWaveBonus() {
    // Show bonus for completing wave
    final bonus = _waveNumber * 50;
    _score += bonus;
    _displayText.text = _score.toString();
    
    // Show bonus text
    final bonusText = TextComponent(
      text: 'WAVE BONUS: +$bonus',
      position: Vector2(size.x * 0.5, size.y * 0.5),
      textRenderer: TextPaint(
        style: TextStyle(
          color: Colors.cyan,
          fontWeight: FontWeight.w900,
          fontSize: 28,
          letterSpacing: 2.0,
          shadows: [
            Shadow(
              color: Colors.cyan.withValues(alpha: 0.8),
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
    
    add(bonusText);
    addScreenShake(5.0, 0.2);
    
    bonusText.add(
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
    
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (bonusText.isMounted) {
        bonusText.add(
          ScaleEffect.to(
            Vector2.all(0.5),
            EffectController(duration: 0.3, curve: Curves.easeIn),
            onComplete: () {
              if (bonusText.isMounted) {
                bonusText.removeFromParent();
              }
            },
          ),
        );
      }
    });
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
  
  void _checkMultiKill() {
    String message;
    Color color;
    
    if (_lastMultiKillCount >= 10) {
      message = 'MEGA KILL!';
      color = Colors.purple;
    } else if (_lastMultiKillCount >= 7) {
      message = 'ULTRA KILL!';
      color = Colors.orange;
    } else if (_lastMultiKillCount >= 5) {
      message = 'RAMPAGE!';
      color = Colors.red;
    } else if (_lastMultiKillCount >= 3) {
      message = 'TRIPLE KILL!';
      color = Colors.yellow;
    } else {
      message = 'DOUBLE KILL!';
      color = Colors.cyan;
    }
    
    add(MultiKillAnnouncement(
      position: Vector2(size.x * 0.5, size.y * 0.35),
      message: message,
      color: color,
    ));
    
    addScreenShake(8.0, 0.2);
    audioManager.playSound('start');
    
    // Reset counter after announcement
    Future.delayed(const Duration(milliseconds: 1200), () {
      _lastMultiKillCount = 0;
    });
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
    _createPowerMeter();
    _createWaveProgressIndicator();
  }
  
  void _createWaveProgressIndicator() {
    _waveProgressText = TextComponent(
      text: 'Wave $_waveNumber: 0%',
      position: Vector2(size.x * 0.5, 100),
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.cyan,
          fontSize: 18,
          fontWeight: FontWeight.bold,
          shadows: [
            Shadow(
              color: Colors.black,
              blurRadius: 3,
              offset: Offset(1, 1),
            ),
          ],
        ),
      ),
      anchor: Anchor.topCenter,
    );
    add(_waveProgressText!);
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
    // Spawn 2-3 asteroids immediately for better engagement
    final random = Random();
    for (var i = 0; i < 3; i++) {
      final asteroid = Asteroid(
        position: Vector2(
          20 + random.nextDouble() * (size.x - 40),
          50 + i * 100, // Stagger initial positions
        ),
        size: 60.0 + random.nextDouble() * 40.0,
      );
      add(asteroid);
    }
  }

  void _createAsteroidSpawner() {
    _asteroidSpawner = SpawnComponent.periodRange(
      factory: (amount) {
        // Progressive difficulty: larger asteroids spawn less frequently
        final random = Random();
        final sizeVariation = random.nextDouble();
        final asteroidSize = sizeVariation > 0.7 ? 120.0 : (sizeVariation > 0.4 ? 90.0 : 60.0);
        
        return Asteroid(
          position: Vector2(
            20 + random.nextDouble() * (size.x - 40),
            -50 - random.nextDouble() * 100, // Start closer to top
          ),
          size: asteroidSize,
        );
      },
      selfPositioning: true,
      minPeriod: 0.5, // Faster spawn for better engagement
      maxPeriod: 1.5, // Max spawn rate for variation
    );

    add(_asteroidSpawner);
  }

  void _createPickupSpawner() {
    _pickupSpawner = SpawnComponent.periodRange(
      factory: (amount) {
        final random = Random();
        // Progressive spawn - better pickups appear as score increases
        PickupType pickupType;
        if (_score > 500) {
          // Higher scores get better pickups more often
          final roll = random.nextDouble();
          if (roll > 0.65) {
            pickupType = PickupType.shield;
          } else if (roll > 0.35) {
            pickupType = PickupType.laser;
          } else if (roll > 0.15) {
            pickupType = PickupType.speed;
          } else {
            pickupType = PickupType.bomb;
          }
        } else {
          // Include speed in regular rotation
          pickupType = PickupType.values[random.nextInt(PickupType.values.length)];
        }
        
        return Pickup(
          position: Vector2(
            20 + random.nextDouble() * size.x,
            -random.nextDouble() * 200,
          ),
          pickUp: pickupType,
        );
      },
      selfPositioning: true,
      minPeriod: 1.2, // Slightly faster for better engagement
      maxPeriod: 4.0, // Reduced from 6 for more frequent pickups
    );

    add(_pickupSpawner);
  }
  
  void _createBossSpawner() {
    _bossSpawnTimer = Timer(
      30.0, // Spawn boss every 30 seconds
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
    
    // Add boss health bar
    if (_bossHealthBar != null && _bossHealthBar!.isMounted) {
      _bossHealthBar!.removeFromParent();
    }
    _bossHealthBar = BossHealthBar();
    _bossHealthBar!.setBoss(boss);
    add(_bossHealthBar!);
    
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
    addScreenShake(8.0, 0.3);
    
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
  
  void _showWaveAnnouncement() {
    final announcement = WaveAnnouncement(
      position: Vector2(size.x * 0.5, size.y * 0.4),
      waveNumber: _waveNumber,
    );
    add(announcement);
    addScreenShake(10.0, 0.3);
    audioManager.playSound('start');
  }
  
  void _createPowerMeter() {
    final powerMeter = PowerMeter();
    add(powerMeter);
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
    // Increment kills for progressive difficulty
    _killsThisWave++;
    
    // Kill streak system
    _killStreak++;
    _streakTimer = _streakTimeout;
    if (_killStreak > _bestStreak) {
      _bestStreak = _killStreak;
    }
    
    // Combo system - increase combo for consecutive kills
    _combo++;
    _comboTimer = _comboTimeout;
    
    // Multi-kill detection - only check on threshold kills
    _lastMultiKillCount++;
    if (_lastMultiKillCount == 2 || _lastMultiKillCount == 3 || 
        _lastMultiKillCount == 5 || _lastMultiKillCount == 7 || 
        _lastMultiKillCount == 10) {
      _checkMultiKill();
    }
    
    // Calculate score with combo and streak multipliers
    final baseScore = isBoss ? amount * 10 : amount;
    final comboMultiplier = _combo > 1 ? 1 + (_combo - 1) * 0.15 : 1.0;
    final streakMultiplier = _killStreak > 5 ? 1 + ((_killStreak - 5) * 0.05) : 1.0;
    final waveMultiplier = 1 + (_waveNumber - 1) * 0.15; // Increased from 0.1
    final totalMultiplier = comboMultiplier * streakMultiplier * waveMultiplier;
    final finalScore = (baseScore * totalMultiplier).round();
    _score += finalScore;
    
    _displayText.text = _score.toString();
    
    // Show floating score
    if (killPosition != null) {
      final scoreColor = isBoss ? Colors.red : Colors.yellow;
      add(FloatingScore(
        position: killPosition.clone(),
        score: finalScore,
        color: scoreColor,
      ));
    }
    
    // Enhanced score animation
    final ScaleEffect effect = ScaleEffect.to(
      Vector2.all(1.3), // Increased for better feedback
      EffectController(
        duration: 0.3,
        alternate: true,
        curve: Curves.elasticOut // More satisfying curve
      )
    );
    _displayText.add(effect);
    
    // Show combo indicator for combos >= 2 (better engagement)
    if (_combo >= 2) {
      _showComboIndicator();
    }
    
    // Show streak indicator for streaks > 5
    if (_killStreak > 5 && _killStreak % 5 == 0) {
      _showKillStreakIndicator();
    }
    
    // Check for score milestones (every 1000 points)
    if (_score > 0 && _score % 1000 == 0) {
      _showMilestone(_score);
    }
  }
  
  void _showKillStreakIndicator() {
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
    // Increased star count and made them more visible for better engagement
    for (var i = 0; i < 20; i++) {
      add(Star()..priority=-10);
    }
  }
   void playerDies(){
    // Update high score and best wave
    if (_score > _highScore) {
      _highScore = _score;
    }
    if (_waveNumber > _bestWave) {
      _bestWave = _waveNumber;
    }
    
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
  _killsThisWave = 0;
  _killsForNextWave = 5;
  _waveNumber = 1;
  _gameTime = 0.0;
  _lastMultiKillCount = 0;
  
  // Remove boss health bar if exists
  if (_bossHealthBar != null && _bossHealthBar!.isMounted) {
    _bossHealthBar!.removeFromParent();
    _bossHealthBar = null;
  }
  
  // Update wave progress
  if (_waveProgressText != null && _waveProgressText!.isMounted) {
    _waveProgressText!.text = 'Wave $_waveNumber: 0%';
  }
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
  _baseAsteroidPeriod = 1.2;
  _baseMaxPeriod = 2.5;
  
  // Reset boss spawn timer
  _bossSpawnTimer?.stop();
  _bossSpawnTimer?.start();
  
  // Create new player
  _createPlayer();
  
  // Resume engine if paused
  if (paused) {
    resumeEngine();
  }
  
  // Show wave 1 announcement
  Future.delayed(const Duration(milliseconds: 500), () {
    _showWaveAnnouncement();
  });
}



}
