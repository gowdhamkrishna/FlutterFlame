import 'package:flutter/material.dart';
import 'package:game_project/game.dart';

class GameOver extends StatefulWidget {
  final Mygame game;
  const GameOver({super.key, required this.game});
  
  @override
  State<GameOver> createState() => _GameOverState();
}

class _GameOverState extends State<GameOver> {
  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color.fromARGB(200, 0, 0, 0),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'Game Over',
            style: TextStyle(
              color: Color.fromARGB(255, 255, 255, 255),
              fontSize: 60,
              fontWeight: FontWeight.bold,
            ),
          ),  
          const SizedBox(height: 50),
          ElevatedButton(
            onPressed: () {
              widget.game.overlays.remove('gameOver');
              widget.game.restartGame();
              
              // Restart button - implement restart logic here
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color.fromARGB(255, 0, 150, 255),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Restart',
              style: TextStyle(fontSize: 24),
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              widget.game.overlays.remove('gameOver');
              widget.game.resetToTitle();
              widget.game.overlays.add('Title');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color.fromARGB(255, 255, 50, 50),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Quit',
              style: TextStyle(fontSize: 24),
            ),
          ),
        ],
      ),
    );
  }
}