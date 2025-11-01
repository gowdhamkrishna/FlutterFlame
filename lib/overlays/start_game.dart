import 'package:flutter/material.dart';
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
    return AnimatedOpacity(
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
            // Animated stars background
            _buildStarField(),
            
            // Main content - Remove SingleChildScrollView and use Column with MainAxisAlignment
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(flex: 1),
                  
                  // Player selection section
                  _buildPlayerSelection(),
                  
                  const SizedBox(height: 20),
                  
                  // Player name
                  _buildPlayerName(),
                  
                  const SizedBox(height: 30),
                  
                  // Sound toggle
                  _buildSoundToggle(),
                  
                  const SizedBox(height: 30),
                  
                  // Start button
                  _buildStartButton(),
                  
                  const Spacer(flex: 1),
                ],
              ),
            ),
          ],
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
    return GestureDetector(
      onTap: _togglePlayer,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.cyan.withValues(alpha: 0.2),
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.cyan.withValues(alpha: 0.5),
            width: 2,
          ),
        ),
        child: Transform.flip(
          flipX: isLeft,
          child: Image.asset(
            'assets/images/arrow_button.png',
            width: 30,
            height: 30,
          ),
        ),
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
    return GestureDetector(
      onTap: _toggleSound,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _soundOn 
              ? Colors.cyan.withValues(alpha: 0.2) 
              : Colors.grey.withValues(alpha: 0.1),
          shape: BoxShape.circle,
          border: Border.all(
            color: _soundOn 
                ? Colors.cyan.withValues(alpha: 0.5) 
                : Colors.grey.withValues(alpha: 0.3),
            width: 2,
          ),
        ),
        child: Image.asset(
          'assets/images/audio_button.png',
          width: 40,
          height: 40,
          color: _soundOn ? null : Colors.grey.withValues(alpha :0.6),
        ),
      ),
    );
  }

  Widget _buildStartButton() {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHoveringStart = true),
      onExit: (_) => setState(() => _isHoveringStart = false),
      child: GestureDetector(
        onTap:(){
        _startGame();
        _opacity=0.0;
        } ,
        child: AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _isHoveringStart ? 1.1 : _pulseAnimation.value,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.cyan.withValues(alpha :0.5),
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Image.asset(
                  'assets/images/start_button.png',
                  width: 150,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class StarFieldPainter extends CustomPainter {
  final double animationValue;
  
  StarFieldPainter(this.animationValue);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white;
    
    for (int i = 0; i < 100; i++) {
      final x = (i * 37.5) % size.width;
      final y = ((i * 67.3 + animationValue * 100) % size.height);
      final sizeStar = (i % 3) + 1.0;
      
      paint.color = Colors.white.withValues(alpha: 0.3 + (i % 5) * 0.1);
      canvas.drawCircle(Offset(x, y), sizeStar, paint);
    }
  }

  @override
  bool shouldRepaint(StarFieldPainter oldDelegate) => true;
}