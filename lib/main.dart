import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:game_project/game.dart';
import 'package:game_project/overlays/game_over.dart';
import 'package:game_project/overlays/start_game.dart';

void main() {
  final instance = Mygame();
  runApp(
    GameWidget(
      game: instance,
      overlayBuilderMap: {
        'gameOver': (context, Mygame game) => GameOver(game: game),
        'Title': (context, Mygame game) => GameStartScreen(game: game),
      },
      initialActiveOverlays: const ['Title'],
    ),
  );
}
