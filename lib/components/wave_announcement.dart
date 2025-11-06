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
              fontWeight: FontWeight.w900,
              fontSize: 56,
              letterSpacing: 5.0,
              shadows: [
                Shadow(
                  color: Colors.orange.withValues(alpha: 0.9),
                  blurRadius: 20,
                  offset: const Offset(0, 0),
                ),
                Shadow(
                  color: Colors.red.withValues(alpha: 0.8),
                  blurRadius: 15,
                  offset: const Offset(2, 2),
                ),
                Shadow(
                  color: Colors.black.withValues(alpha: 0.9),
                  blurRadius: 10,
                  offset: const Offset(4, 4),
                ),
              ],
            ),
          ),
          anchor: Anchor.center,
        );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    
    // Dramatic entrance animation
    add(
      SequenceEffect([
        ScaleEffect.to(
          Vector2.zero(),
          EffectController(duration: 0.0),
        ),
        ScaleEffect.to(
          Vector2.all(1.5),
          EffectController(duration: 0.3, curve: Curves.easeOut),
        ),
        ScaleEffect.to(
          Vector2.all(1.0),
          EffectController(duration: 0.2, curve: Curves.easeIn),
        ),
        ScaleEffect.to(
          Vector2.all(1.1),
          EffectController(duration: 0.15, curve: Curves.easeInOut),
        ),
        ScaleEffect.to(
          Vector2.all(1.0),
          EffectController(duration: 0.15, curve: Curves.easeInOut),
        ),
      ]),
    );
    
    // Manual fade out after delay
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (isMounted) {
        add(
          ScaleEffect.to(
            Vector2.all(0.8),
            EffectController(duration: 0.3, curve: Curves.easeIn),
            onComplete: () {
              if (isMounted) {
                removeFromParent();
              }
            },
          ),
        );
      }
    });
    
    // Rotation shake effect
    add(
      SequenceEffect([
        RotateEffect.to(
          0.1,
          EffectController(duration: 0.15, curve: Curves.easeInOut),
        ),
        RotateEffect.to(
          -0.1,
          EffectController(duration: 0.15, curve: Curves.easeInOut),
        ),
        RotateEffect.to(
          0.05,
          EffectController(duration: 0.1, curve: Curves.easeInOut),
        ),
        RotateEffect.to(
          0,
          EffectController(duration: 0.1, curve: Curves.easeInOut),
        ),
      ]),
    );
  }
}
