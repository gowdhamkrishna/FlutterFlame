import 'dart:math';
import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/material.dart';

class FloatingScore extends TextComponent {
  FloatingScore({
    required super.position,
    required int score,
    Color? color,
  }) : super(
          text: '+$score',
          textRenderer: TextPaint(
            style: TextStyle(
              color: color ?? Colors.yellow,
              fontSize: 24,
              fontWeight: FontWeight.bold,
              shadows: [
                Shadow(
                  color: Colors.black,
                  blurRadius: 4,
                  offset: const Offset(1, 1),
                ),
              ],
            ),
          ),
          anchor: Anchor.center,
        );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    
    final random = Random();
    final offsetX = (random.nextDouble() - 0.5) * 40;
    
    // Animate upward with fade
    add(
      SequenceEffect([
        MoveByEffect(
          Vector2(offsetX, -60),
          EffectController(duration: 0.8, curve: Curves.easeOut),
        ),
      ]),
    );
    
    // Scale animation
    add(
      SequenceEffect([
        ScaleEffect.to(
          Vector2.all(1.3),
          EffectController(duration: 0.1, curve: Curves.easeOut),
        ),
        ScaleEffect.to(
          Vector2.all(1.0),
          EffectController(duration: 0.2, curve: Curves.easeIn),
        ),
        ScaleEffect.to(
          Vector2.all(0.8),
          EffectController(duration: 0.5, curve: Curves.easeIn),
        ),
      ]),
    );
    
    // Remove after animation
    Future.delayed(const Duration(milliseconds: 800), () {
      if (isMounted) {
        removeFromParent();
      }
    });
  }
}

