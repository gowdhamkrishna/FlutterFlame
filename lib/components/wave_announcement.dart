import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/material.dart';

class WaveAnnouncement extends TextComponent {
  WaveAnnouncement({
    required super.position,
    required int waveNumber,
  }) : super(
          text: 'WAVE $waveNumber',
          textRenderer: TextPaint(
            style: TextStyle(
              color: Colors.yellow,
              fontWeight: FontWeight.bold,
              fontSize: 48,
              letterSpacing: 2.0,
              shadows: [
                Shadow(
                  color: Colors.black,
                  blurRadius: 4,
                  offset: const Offset(2, 2),
                ),
              ],
            ),
          ),
          anchor: Anchor.center,
        );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    
    // Simple entrance animation for performance
    add(
      SequenceEffect([
        ScaleEffect.to(
          Vector2.zero(),
          EffectController(duration: 0.0),
        ),
        ScaleEffect.to(
          Vector2.all(1.2),
          EffectController(duration: 0.2, curve: Curves.easeOut),
        ),
        ScaleEffect.to(
          Vector2.all(1.0),
          EffectController(duration: 0.15, curve: Curves.easeIn),
        ),
      ]),
    );
    
    // Simple fade out
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (isMounted) {
        add(
          ScaleEffect.to(
            Vector2.all(0.5),
            EffectController(duration: 0.2, curve: Curves.easeIn),
            onComplete: () {
              if (isMounted) {
                removeFromParent();
              }
            },
          ),
        );
      }
    });
  }
}
