import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/material.dart';

class MultiKillAnnouncement extends TextComponent {
  MultiKillAnnouncement({
    required super.position,
    required String message,
    required Color color,
  }) : super(
          text: message,
          textRenderer: TextPaint(
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w900,
              fontSize: 32,
              letterSpacing: 3.0,
              shadows: [
                Shadow(
                  color: Colors.black.withValues(alpha: 0.9),
                  blurRadius: 10,
                  offset: const Offset(2, 2),
                ),
                Shadow(
                  color: color.withValues(alpha: 0.5),
                  blurRadius: 15,
                  offset: const Offset(0, 0),
                ),
              ],
            ),
          ),
          anchor: Anchor.center,
        );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    
    // Dramatic entrance
    add(
      SequenceEffect([
        ScaleEffect.to(
          Vector2.zero(),
          EffectController(duration: 0.0),
        ),
        ScaleEffect.to(
          Vector2.all(1.5),
          EffectController(duration: 0.2, curve: Curves.easeOut),
        ),
        ScaleEffect.to(
          Vector2.all(1.0),
          EffectController(duration: 0.15, curve: Curves.easeIn),
        ),
      ]),
    );
    
    // Shake effect
    add(
      SequenceEffect([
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
          EffectController(duration: 0.1, curve: Curves.easeInOut),
        ),
      ]),
    );
    
    // Remove after delay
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

