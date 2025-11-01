import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:game_project/game.dart';

class GameOver extends StatefulWidget {
  final Mygame game;
  const GameOver({super.key, required this.game});
  
  @override
  State<GameOver> createState() => _GameOverState();
}

class _GameOverState extends State<GameOver> {
  // TV Navigation FocusNodes
  final FocusNode _restartButtonFocus = FocusNode();
  final FocusNode _quitButtonFocus = FocusNode();
  
  @override
  void initState() {
    super.initState();
    // Auto-focus restart button for TV
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _restartButtonFocus.requestFocus();
    });
  }
  
  @override
  void dispose() {
    _restartButtonFocus.dispose();
    _quitButtonFocus.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      autofocus: true,
      focusNode: FocusNode(),
      onKeyEvent: (KeyEvent event) {
        // Handle global D-pad navigation
        if (event is KeyDownEvent) {
          // ESC/Back button support - return to title
          if (event.logicalKey == LogicalKeyboardKey.escape ||
              event.logicalKey == LogicalKeyboardKey.goBack) {
            widget.game.overlays.remove('gameOver');
            widget.game.resetToTitle();
            widget.game.overlays.add('Title');
          }
        }
      },
      child: Container(
        color: const Color.fromARGB(200, 0, 0, 0),
        alignment: Alignment.center,
        child: FocusScope(
          autofocus: true,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
          RepaintBoundary(
            child: Column(
              children: [
                const Text(
                  'Game Over',
                  style: TextStyle(
                    color: Color.fromARGB(255, 255, 255, 255),
                    fontSize: 60,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                Builder(
                  builder: (context) {
                    final score = widget.game.getScore();
                    final bestStreak = widget.game.getBestStreak();
                    final wave = widget.game.getWaveNumber();
                    return Column(
                      children: [
                        Text(
                          'Final Score: $score',
                          style: const TextStyle(
                            color: Colors.yellow,
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Best Streak: $bestStreak kills',
                          style: const TextStyle(
                            color: Colors.orange,
                            fontSize: 24,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Waves Survived: $wave',
                          style: const TextStyle(
                            color: Colors.cyan,
                            fontSize: 24,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),  
          const SizedBox(height: 50),
          Focus(
            focusNode: _restartButtonFocus,
            onKeyEvent: (node, event) {
              if (event is KeyDownEvent) {
                if (event.logicalKey == LogicalKeyboardKey.select ||
                    event.logicalKey == LogicalKeyboardKey.enter) {
                  widget.game.overlays.remove('gameOver');
                  widget.game.restartGame();
                  return KeyEventResult.handled;
                } else if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
                  _quitButtonFocus.requestFocus();
                  return KeyEventResult.handled;
                } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
                  // Circular navigation - from top to bottom
                  _quitButtonFocus.requestFocus();
                  return KeyEventResult.handled;
                } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft ||
                           event.logicalKey == LogicalKeyboardKey.arrowRight) {
                  // Horizontal navigation between buttons
                  _quitButtonFocus.requestFocus();
                  return KeyEventResult.handled;
                }
              }
              return KeyEventResult.ignored;
            },
            child: Builder(
              builder: (context) {
                final isFocused = Focus.of(context).hasFocus && _restartButtonFocus.hasFocus;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  child: ElevatedButton(
                    onPressed: () {
                      widget.game.overlays.remove('gameOver');
                      widget.game.restartGame();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color.fromARGB(255, 0, 150, 255),
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(
                        horizontal: isFocused ? 60 : 50,
                        vertical: isFocused ? 20 : 15,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(
                          color: isFocused ? Colors.cyan : Colors.transparent,
                          width: isFocused ? 3 : 0,
                        ),
                      ),
                      elevation: isFocused ? 15 : 5,
                      shadowColor: isFocused 
                          ? Colors.cyan.withValues(alpha: 0.8)
                          : Colors.black.withValues(alpha: 0.3),
                    ),
                    child: Text(
                      'Restart',
                      style: TextStyle(
                        fontSize: isFocused ? 26 : 24,
                        fontWeight: isFocused ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          Focus(
            focusNode: _quitButtonFocus,
            onKeyEvent: (node, event) {
              if (event is KeyDownEvent) {
                if (event.logicalKey == LogicalKeyboardKey.select ||
                    event.logicalKey == LogicalKeyboardKey.enter) {
                  widget.game.overlays.remove('gameOver');
                  widget.game.resetToTitle();
                  widget.game.overlays.add('Title');
                  return KeyEventResult.handled;
                } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
                  _restartButtonFocus.requestFocus();
                  return KeyEventResult.handled;
                } else if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
                  // Circular navigation - from bottom to top
                  _restartButtonFocus.requestFocus();
                  return KeyEventResult.handled;
                } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft ||
                           event.logicalKey == LogicalKeyboardKey.arrowRight) {
                  // Horizontal navigation between buttons
                  _restartButtonFocus.requestFocus();
                  return KeyEventResult.handled;
                }
              }
              return KeyEventResult.ignored;
            },
            child: Builder(
              builder: (context) {
                final isFocused = Focus.of(context).hasFocus && _quitButtonFocus.hasFocus;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  child: ElevatedButton(
                    onPressed: () {
                      widget.game.overlays.remove('gameOver');
                      widget.game.resetToTitle();
                      widget.game.overlays.add('Title');
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color.fromARGB(255, 255, 50, 50),
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(
                        horizontal: isFocused ? 60 : 50,
                        vertical: isFocused ? 20 : 15,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(
                          color: isFocused ? Colors.redAccent : Colors.transparent,
                          width: isFocused ? 3 : 0,
                        ),
                      ),
                      elevation: isFocused ? 15 : 5,
                      shadowColor: isFocused 
                          ? Colors.redAccent.withValues(alpha: 0.8)
                          : Colors.black.withValues(alpha: 0.3),
                    ),
                    child: Text(
                      'Quit',
                      style: TextStyle(
                        fontSize: isFocused ? 26 : 24,
                        fontWeight: isFocused ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
            ],
          ),
        ),
      ),
    );
  }
}