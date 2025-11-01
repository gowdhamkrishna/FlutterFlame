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
  late Animation<double> _floatAnimation;
  late Animation<double> _pulseAnimation;
  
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
  }

  @override
  void dispose() {
    _floatController.dispose();
    _pulseController.dispose();
    _starController.dispose();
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
        // Handle TV remote navigation
        if (event is KeyDownEvent) {
          if (event.logicalKey == LogicalKeyboardKey.arrowLeft ||
              event.logicalKey == LogicalKeyboardKey.arrowRight) {
            _togglePlayer();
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
              
              // Main content - Remove SingleChildScrollView and use Column with MainAxisAlignment
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Spacer(flex: 1),
                    
                    // Player selection section
                    RepaintBoundary(
                      child: _buildPlayerSelection(),
                    ),
                    
                    const SizedBox(height: 20),
                    
                    // Player name
                    RepaintBoundary(
                      child: _buildPlayerName(),
                    ),
                    
                    const SizedBox(height: 30),
                    
                    // Sound toggle
                    RepaintBoundary(
                      child: _buildSoundToggle(),
                    ),
                    
                    const SizedBox(height: 30),
                    
                    // Start button
                    RepaintBoundary(
                      child: _buildStartButton(),
                    ),
                    
                    const Spacer(flex: 1),
                  ],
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

  Widget _buildPlayerSelection() {
    return Container(
      padding: const EdgeInsets.all(15),
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.cyan.withValues(alpha: 0.2),
          width: 2,
        ),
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
                            Colors.cyan.withValues(alpha:0.3),
                            Colors.transparent,
                          ],
                        ),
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
      child: Text(
        _playerNames[_currentPlayerIndex],
        key: ValueKey(_currentPlayerIndex),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.5,
        ),
      ),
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
                animation: _pulseAnimation,
                builder: (context, child) {
                  final effectiveScale = (isFocused || _isHoveringStart) 
                      ? 1.15 
                      : _pulseAnimation.value;
                  return Transform.scale(
                    scale: effectiveScale,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: [
                          BoxShadow(
                            color: (isFocused || _isHoveringStart)
                                ? Colors.cyan.withValues(alpha: 0.8)
                                : Colors.cyan.withValues(alpha: 0.5),
                            blurRadius: isFocused ? 30 : 20,
                            spreadRadius: isFocused ? 4 : 2,
                          ),
                        ],
                      ),
                      child: Image.asset(
                        'assets/images/start_button.png',
                        width: isFocused ? 165 : 150,
                        cacheWidth: isFocused ? 165 : 150,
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