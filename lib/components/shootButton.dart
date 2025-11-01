import 'dart:async';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:game_project/components/player.dart';
import 'package:game_project/game.dart';

class Shootbutton extends SpriteComponent
    with HasGameReference<Mygame>, TapCallbacks {
  @override
  FutureOr<void> onLoad() async {
    sprite = await game.loadSprite('shoot_button.png');
    size = Vector2.all(100); 
    anchor = Anchor.center;
    position = Vector2(game.size.x * 0.85, game.size.y * 0.75);
    priority = 10;
    return super.onLoad();
  }

  @override
  void onTapDown(TapDownEvent event) {
    super.onTapDown(event);
    Player.startShooting();
  }

  @override
  void onTapUp(TapUpEvent event) {
    super.onTapUp(event);
    Player.stopShooting();
  }

  @override
  void onTapCancel(TapCancelEvent event) {
    super.onTapCancel(event);
    Player.stopShooting(); // safety for when user drags off button
  }
}
