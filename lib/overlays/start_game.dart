import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:game_project/game.dart';

class GameStartScreen extends StatefulWidget {
  final Mygame game;
  const GameStartScreen({super.key, required this.game});
  
  @override
  State<GameStartScreen> createState() => _GameStartScreenState();
}

class _GameStartScreenState extends State<GameStartScreen> with TickerProviderStateMixin {
  double _opacity = 0.0;
  late AnimationController _floatController;
  late AnimationController _pulseController;
  late AnimationController _starController;
  late AnimationController _titleController;
  late AnimationController _glowController;
  late AnimationController _statsController;
  late Animation<double> _floatAnimation;
  late Animation<double> _pulseAnimation;
  late Animation<double> _titleAnimation;
  late Animation<double> _glowAnimation;
  late Animation<double> _statsAnimation;
  
  // TV Navigation FocusNodes
  final FocusNode _leftArrowFocus = FocusNode();
  final FocusNode _rightArrowFocus = FocusNode();
  final FocusNode _soundToggleFocus = FocusNode();
  final FocusNode _startButtonFocus = FocusNode();
  
  final List<String> _playerImages = [
    'assets/images/player_blue_off.png',
    'assets/images/player_red_off.png',
    'assets/images/player_green_off.png',
    'assets/images/player_purple_off.png',
  ];
  
  final List<String> _playerNames = [
    'Blue Fighter',
    'Red Hunter',
    'Green Striker',
    'Purple Phantom',
  ];
  
  int _currentPlayerIndex = 0;
  bool _soundOn = true;
  bool _isHoveringStart = false;

  @override
  void initState() {
    super.initState();
    widget.game.audioManager.playMusic();
    
    // Auto-focus first element for TV navigation
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _leftArrowFocus.requestFocus();
      }
    });
    
    // Fade in animation
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) {
        setState(() {
          _opacity = 1.0;
        });
      }
    });
    
    // Floating animation for player ship
    _floatController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);
    
    _floatAnimation = Tween<double>(begin: -10, end: 10).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeInOut),
    );
    
    // Pulse animation for start button
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
    
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    
    // Star rotation animation
    _starController = AnimationController(
      duration: const Duration(seconds: 20),
      vsync: this,
    )..repeat();
    
    // Title animation
    _titleController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat(reverse: true);
    
    _titleAnimation = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _titleController, curve: Curves.easeInOut),
    );
    
    // Glow animation
    _glowController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
    
    _glowAnimation = Tween<double>(begin: 0.3, end: 0.7).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );
    
    // Stats animation for engaging display
    _statsController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat(reverse: true);
    
    _statsAnimation = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _statsController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _floatController.dispose();
    _pulseController.dispose();
    _starController.dispose();
    _titleController.dispose();
    _glowController.dispose();
    _statsController.dispose();
    // Dispose focus nodes
    _leftArrowFocus.dispose();
    _rightArrowFocus.dispose();
    _soundToggleFocus.dispose();
    _startButtonFocus.dispose();
    super.dispose();
  }

  void _togglePlayer() {
    widget.game.audioManager.playSound('click');
    setState(() {
      _currentPlayerIndex = (widget.game.colorIndex + 1) % _playerImages.length;
      widget.game.colorIndex = _currentPlayerIndex;
    });
  }

  void _toggleSound() {
    setState(() {
      _soundOn= widget.game.audioManager.musicEnabled;
      widget.game.audioManager.toggleMusic();
    });
  }

  void _startGame() {
    widget.game.audioManager.playSound('start');
    widget.game.selectedPlayerIndex = _currentPlayerIndex;
    widget.game.startGame();
  }

  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      autofocus: true,
      focusNode: FocusNode(),
      onKeyEvent: (KeyEvent event) {
        // Handle global D-pad navigation shortcuts
        if (event is KeyDownEvent) {
          // Quick player toggle with left/right when no specific focus
          if (event.logicalKey == LogicalKeyboardKey.arrowLeft ||
              event.logicalKey == LogicalKeyboardKey.arrowRight) {
            // Check if no specific element is focused
            if (!_leftArrowFocus.hasFocus && 
                !_rightArrowFocus.hasFocus && 
                !_soundToggleFocus.hasFocus && 
                !_startButtonFocus.hasFocus) {
              _togglePlayer();
            }
          }
        }
      },
      child: AnimatedOpacity(
        onEnd: () {
          if(_opacity==0.0){
            widget.game.overlays.remove('Title');
          }
        },
        opacity: _opacity,
        duration: const Duration(milliseconds: 500),
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF0a0e27),
                Color(0xFF1a1e3e),
                Color(0xFF0a0e27),
              ],
            ),
          ),
          child: Stack(
            children: [
              // Animated stars background - optimized with RepaintBoundary
              RepaintBoundary(
                child: _buildStarField(),
              ),
              
              // Main content - Use SingleChildScrollView to prevent overflow
              Center(
                child: FocusScope(
                  autofocus: true,
                  child: SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: MediaQuery.of(context).size.height,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(height: MediaQuery.of(context).size.height * 0.05),
                          
                          // Game Title with enhanced entrance
                          RepaintBoundary(
                            child: _buildGameTitle(),
                          ),
                          
                          SizedBox(height: MediaQuery.of(context).size.height * 0.03),
                          
                          // Player selection section
                          RepaintBoundary(
                            child: _buildPlayerSelection(),
                          ),
                          
                          SizedBox(height: MediaQuery.of(context).size.height * 0.015),
                          
                          // Player name
                          RepaintBoundary(
                            child: _buildPlayerName(),
                          ),
                          
                          SizedBox(height: MediaQuery.of(context).size.height * 0.02),
                          
                          // Stats display (replaces static subtitle)
                          RepaintBoundary(
                            child: _buildStatsDisplay(),
                          ),
                          
                          SizedBox(height: MediaQuery.of(context).size.height * 0.03),
                          
                          // Sound toggle
                          RepaintBoundary(
                            child: _buildSoundToggle(),
                          ),
                          
                          SizedBox(height: MediaQuery.of(context).size.height * 0.03),
                          
                          // Start button
                          RepaintBoundary(
                            child: _buildStartButton(),
                          ),
                          
                          SizedBox(height: MediaQuery.of(context).size.height * 0.05),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStarField() {
    return AnimatedBuilder(
      animation: _starController,
      builder: (context, child) {
        return CustomPaint(
          painter: StarFieldPainter(_starController.value),
          size: Size.infinite,
        );
      },
    );
  }

  Widget _buildGameTitle() {
    return AnimatedBuilder(
      animation: Listenable.merge([_titleAnimation, _glowAnimation]),
      builder: (context, child) {
        return Transform.scale(
          scale: _titleAnimation.value,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 35, vertical: 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(25),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.cyan.withValues(alpha: 0.15 + _glowAnimation.value * 0.25),
                  Colors.blue.withValues(alpha: 0.1 + _glowAnimation.value * 0.2),
                  Colors.purple.withValues(alpha: 0.15 + _glowAnimation.value * 0.25),
                ],
              ),
              border: Border.all(
                color: Colors.cyan.withValues(alpha: 0.3 + _glowAnimation.value * 0.3),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.cyan.withValues(alpha: _glowAnimation.value * 0.7),
                  blurRadius: 35 + _glowAnimation.value * 10,
                  spreadRadius: 5 + _glowAnimation.value * 2,
                ),
                BoxShadow(
                  color: Colors.blue.withValues(alpha: _glowAnimation.value * 0.5),
                  blurRadius: 25 + _glowAnimation.value * 5,
                  spreadRadius: 2,
                ),
                BoxShadow(
                  color: Colors.purple.withValues(alpha: _glowAnimation.value * 0.4),
                  blurRadius: 20,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Column(
              children: [
                ShaderMask(
                  shaderCallback: (bounds) => LinearGradient(
                    colors: [
                      Colors.cyan,
                      Colors.white,
                      Colors.cyan,
                    ],
                    stops: [
                      0.0 + _glowAnimation.value * 0.1,
                      0.5,
                      1.0 - _glowAnimation.value * 0.1,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ).createShader(bounds),
                  child: const Text(
                    'ASTEROID ASSAULT',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 52,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 5.0,
                      shadows: [
                        Shadow(
                          color: Colors.black,
                          blurRadius: 12,
                          offset: Offset(3, 3),
                        ),
                        Shadow(
                          color: Colors.black,
                          blurRadius: 8,
                          offset: Offset(2, 2),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                AnimatedBuilder(
                  animation: _glowAnimation,
                  builder: (context, child) {
                    return Container(
                      width: 220 + _glowAnimation.value * 20,
                      height: 4,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.transparent,
                            Colors.cyan.withValues(alpha: 0.7 + _glowAnimation.value * 0.3),
                            Colors.blue.withValues(alpha: 0.6 + _glowAnimation.value * 0.4),
                            Colors.cyan.withValues(alpha: 0.7 + _glowAnimation.value * 0.3),
                            Colors.transparent,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.cyan.withValues(alpha: _glowAnimation.value * 0.8),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPlayerSelection() {
    return AnimatedBuilder(
      animation: _glowAnimation,
      builder: (context, child) {
        return Container(
          padding: const EdgeInsets.all(15),
          margin: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.08 + _glowAnimation.value * 0.04),
                Colors.cyan.withValues(alpha: 0.05 + _glowAnimation.value * 0.03),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.cyan.withValues(alpha: 0.3 + _glowAnimation.value * 0.2),
              width: 2 + _glowAnimation.value * 0.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.cyan.withValues(alpha: _glowAnimation.value * 0.3),
                blurRadius: 15 + _glowAnimation.value * 10,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Column(
            children: [
              const Text(
                'SELECT YOUR SHIP',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 15),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Left arrow
                  _buildArrowButton(true),
                  
                  const SizedBox(width: 30),
                  
                  // Player ship with floating animation
                  AnimatedBuilder(
                    animation: _floatAnimation,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(0, _floatAnimation.value),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                Colors.cyan.withValues(alpha: 0.4 + _glowAnimation.value * 0.2),
                                Colors.transparent,
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.cyan.withValues(alpha: _glowAnimation.value * 0.5),
                                blurRadius: 20,
                                spreadRadius: 5,
                              ),
                            ],
                          ),
                          child: Image.asset(
                            _playerImages[_currentPlayerIndex],
                            width: 80,
                            height: 80,
                          ),
                        ),
                      );
                    },
                  ),
                  
                  const SizedBox(width: 30),
                  
                  // Right arrow
                  _buildArrowButton(false),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildArrowButton(bool isLeft) {
    final focusNode = isLeft ? _leftArrowFocus : _rightArrowFocus;
    return Focus(
      focusNode: focusNode,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent) {
          if (event.logicalKey == LogicalKeyboardKey.select ||
              event.logicalKey == LogicalKeyboardKey.enter) {
            _togglePlayer();
            return KeyEventResult.handled;
          } else if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
            // Move to sound toggle when pressing down
            _soundToggleFocus.requestFocus();
            return KeyEventResult.handled;
          } else if (isLeft && event.logicalKey == LogicalKeyboardKey.arrowRight) {
            // Move from left to right arrow
            _rightArrowFocus.requestFocus();
            return KeyEventResult.handled;
          } else if (!isLeft && event.logicalKey == LogicalKeyboardKey.arrowLeft) {
            // Move from right to left arrow
            _leftArrowFocus.requestFocus();
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: Builder(
        builder: (context) {
          final isFocused = Focus.of(context).hasFocus && focusNode.hasFocus;
          return GestureDetector(
            onTap: _togglePlayer,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: EdgeInsets.all(isFocused ? 15 : 10),
              decoration: BoxDecoration(
                color: isFocused 
                    ? Colors.cyan.withValues(alpha: 0.4)
                    : Colors.cyan.withValues(alpha: 0.2),
                shape: BoxShape.circle,
                border: Border.all(
                  color: isFocused
                      ? Colors.cyan
                      : Colors.cyan.withValues(alpha: 0.5),
                  width: isFocused ? 3 : 2,
                ),
                boxShadow: isFocused ? [
                  BoxShadow(
                    color: Colors.cyan.withValues(alpha: 0.6),
                    blurRadius: 15,
                    spreadRadius: 3,
                  ),
                ] : null,
              ),
              child: Transform.scale(
                scale: isFocused ? 1.15 : 1.0,
                child: Transform.flip(
                  flipX: isLeft,
                  child: Image.asset(
                    'assets/images/arrow_button.png',
                    width: isFocused ? 35 : 30,
                    height: isFocused ? 35 : 30,
                    cacheWidth: isFocused ? 35 : 30,
                    cacheHeight: isFocused ? 35 : 30,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPlayerName() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      transitionBuilder: (Widget child, Animation<double> animation) {
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.8, end: 1.0).animate(animation),
            child: child,
          ),
        );
      },
      child: Text(
        _playerNames[_currentPlayerIndex],
        key: ValueKey(_currentPlayerIndex),
        style: TextStyle(
          color: Colors.cyan,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: 2.0,
          shadows: [
            Shadow(
              color: Colors.cyan.withValues(alpha: 0.6),
              blurRadius: 10,
              offset: const Offset(0, 0),
            ),
            const Shadow(
              color: Colors.black,
              blurRadius: 5,
              offset: Offset(2, 2),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsDisplay() {
    final highScore = widget.game.getHighScore();
    final bestStreak = widget.game.getBestStreak();
    final bestTotalKills = widget.game.getBestTotalKills();
    
    return AnimatedBuilder(
      animation: _statsAnimation,
      builder: (context, child) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 15),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.cyan.withValues(alpha: 0.1 + _statsAnimation.value * 0.05),
                Colors.blue.withValues(alpha: 0.08 + _statsAnimation.value * 0.03),
              ],
            ),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: Colors.cyan.withValues(alpha: 0.2 + _statsAnimation.value * 0.2),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.cyan.withValues(alpha: _statsAnimation.value * 0.2),
                blurRadius: 10 + _statsAnimation.value * 5,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // High Score
              _buildStatItem(
                icon: '🏆',
                label: 'High Score',
                value: highScore > 0 ? highScore.toString() : '---',
                color: Colors.yellow,
              ),
              
              // Best Streak
              _buildStatItem(
                icon: '⚡',
                label: 'Best Streak',
                value: bestStreak > 0 ? '$bestStreak' : '---',
                color: Colors.orange,
              ),
              
              // Best Total Kills (replaces wave)
              _buildStatItem(
                icon: '💥',
                label: 'Best Kills',
                value: bestTotalKills > 0 ? '$bestTotalKills' : '---',
                color: Colors.cyan,
              ),
            ],
          ),
        );
      },
    );
  }
  
  Widget _buildStatItem({
    required String icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          icon,
          style: const TextStyle(fontSize: 24),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 20,
            fontWeight: FontWeight.bold,
            shadows: [
              Shadow(
                color: color.withValues(alpha: 0.6),
                blurRadius: 8,
                offset: const Offset(0, 0),
              ),
            ],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color: Colors.white70,
            fontSize: 10,
            letterSpacing: 1.0,
          ),
        ),
      ],
    );
  }

  Widget _buildSoundToggle() {
    return Focus(
      focusNode: _soundToggleFocus,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent) {
          if (event.logicalKey == LogicalKeyboardKey.select ||
              event.logicalKey == LogicalKeyboardKey.enter) {
            _toggleSound();
            return KeyEventResult.handled;
          } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
            // Move to arrow buttons when pressing up
            _leftArrowFocus.requestFocus();
            return KeyEventResult.handled;
          } else if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
            // Move to start button when pressing down
            _startButtonFocus.requestFocus();
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: Builder(
        builder: (context) {
          final isFocused = Focus.of(context).hasFocus && _soundToggleFocus.hasFocus;
          return GestureDetector(
            onTap: _toggleSound,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: EdgeInsets.all(isFocused ? 16 : 12),
              decoration: BoxDecoration(
                color: _soundOn 
                    ? Colors.cyan.withValues(alpha: isFocused ? 0.4 : 0.2)
                    : Colors.grey.withValues(alpha: isFocused ? 0.2 : 0.1),
                shape: BoxShape.circle,
                border: Border.all(
                  color: _soundOn 
                      ? (isFocused ? Colors.cyan : Colors.cyan.withValues(alpha: 0.5))
                      : Colors.grey.withValues(alpha: isFocused ? 0.5 : 0.3),
                  width: isFocused ? 3 : 2,
                ),
                boxShadow: isFocused ? [
                  BoxShadow(
                    color: (_soundOn ? Colors.cyan : Colors.grey)
                        .withValues(alpha: 0.6),
                    blurRadius: 15,
                    spreadRadius: 3,
                  ),
                ] : null,
              ),
              child: Transform.scale(
                scale: isFocused ? 1.15 : 1.0,
                child: Image.asset(
                  'assets/images/audio_button.png',
                  width: isFocused ? 46 : 40,
                  height: isFocused ? 46 : 40,
                  cacheWidth: isFocused ? 46 : 40,
                  cacheHeight: isFocused ? 46 : 40,
                  color: _soundOn ? null : Colors.grey.withValues(alpha :0.6),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStartButton() {
    return Focus(
      focusNode: _startButtonFocus,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent) {
          if (event.logicalKey == LogicalKeyboardKey.select ||
              event.logicalKey == LogicalKeyboardKey.enter) {
            _startGame();
            _opacity = 0.0;
            return KeyEventResult.handled;
          } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
            // Move to sound toggle when pressing up
            _soundToggleFocus.requestFocus();
            return KeyEventResult.handled;
          } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft ||
                     event.logicalKey == LogicalKeyboardKey.arrowRight) {
            // Move to arrow buttons when pressing left/right
            _leftArrowFocus.requestFocus();
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: Builder(
        builder: (context) {
          final isFocused = Focus.of(context).hasFocus && _startButtonFocus.hasFocus;
          return MouseRegion(
            onEnter: (_) => setState(() => _isHoveringStart = true),
            onExit: (_) => setState(() => _isHoveringStart = false),
            child: GestureDetector(
              onTap: () {
                _startGame();
                _opacity = 0.0;
              },
              child: AnimatedBuilder(
                animation: Listenable.merge([_pulseAnimation, _glowAnimation]),
                builder: (context, child) {
                  final effectiveScale = (isFocused || _isHoveringStart) 
                      ? 1.18 
                      : _pulseAnimation.value;
                  final glowIntensity = (isFocused || _isHoveringStart) 
                      ? 0.9 
                      : (0.5 + _glowAnimation.value * 0.3);
                  
                  return Transform.scale(
                    scale: effectiveScale,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: EdgeInsets.symmetric(
                        horizontal: isFocused ? 20 : 15,
                        vertical: isFocused ? 18 : 15,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: (isFocused || _isHoveringStart) 
                            ? Border.all(
                                color: Colors.cyan.withValues(alpha: 0.8),
                                width: 2,
                              )
                            : null,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.cyan.withValues(alpha: glowIntensity),
                            blurRadius: isFocused ? 35 : (20 + _glowAnimation.value * 5),
                            spreadRadius: isFocused ? 6 : (2 + _glowAnimation.value * 1),
                          ),
                          if (isFocused || _isHoveringStart)
                            BoxShadow(
                              color: Colors.blue.withValues(alpha: 0.6),
                              blurRadius: 25,
                              spreadRadius: 3,
                            ),
                        ],
                      ),
                      child: Image.asset(
                        'assets/images/start_button.png',
                        width: isFocused ? 170 : 150,
                        cacheWidth: isFocused ? 170 : 150,
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class StarFieldPainter extends CustomPainter {
  final double animationValue;
  static const int _starCount = 60; // Further reduced from 80 for better performance
  static final List<double> _cachedSizes = List.generate(_starCount, (i) => (i % 3) + 1.0);
  static final List<double> _cachedAlphas = List.generate(_starCount, (i) => 0.3 + (i % 5) * 0.1);
  
  StarFieldPainter(this.animationValue);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = false; // Disable anti-aliasing for better performance on TV
    
    // Use cached values for better performance
    // Optimized loop with pre-calculated values
    for (int i = 0; i < _starCount; i++) {
      final x = (i * 37.5) % size.width;
      final y = ((i * 67.3 + animationValue * 100) % size.height);
      
      // Only draw if on screen (optimization)
      if (y >= 0 && y <= size.height) {
        paint.color = Colors.white.withValues(alpha: _cachedAlphas[i]);
        canvas.drawCircle(
          Offset(x, y), 
          _cachedSizes[i], 
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(StarFieldPainter oldDelegate) {
    // More aggressive repaint prevention
    return (oldDelegate.animationValue - animationValue).abs() > 0.02;
  }
}