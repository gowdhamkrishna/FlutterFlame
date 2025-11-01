import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame/particles.dart';
import 'package:flutter/animation.dart';
import 'package:game_project/game.dart';

enum ExplosionType { dust, smoke, fire }

class Explosion extends PositionComponent with HasPaint,HasGameReference <Mygame>{
  final double explsionSize;
  final ExplosionType explosion;
  final _random = Random();

  Explosion({
    required super.position,
    required this.explsionSize,
    required this.explosion,
  }) : super(size: Vector2.all(explsionSize * 2), anchor: Anchor.center);

  @override
  FutureOr<void> onLoad() async {
    int rand=_random.nextInt(2)+1;
    game.audioManager.playSound('explode$rand');
    await super.onLoad();

    _createFlash();
    _createParticles();

    add(
      OpacityEffect.fadeOut(
        EffectController(duration: 1.2, curve: Curves.easeOut),
        onComplete: () {
          removeFromParent();
        },
      ),
    );
  }

  void _createFlash() {
    final circle = CircleComponent(
      radius: explsionSize * 0.6,
      paint: Paint()..color = const Color.fromARGB(255, 255, 253, 253),
      anchor: Anchor.center,
      position: size / 2,
    );

    final fade = OpacityEffect.fadeOut(EffectController(duration: 0.3));
    circle.add(fade);
    add(circle);
  }

  List<Color> _returnColors(ExplosionType explosion) {
    switch (explosion) {
      case ExplosionType.dust:
        return [
          const Color(0xFFA0522D), // sienna (dusty brown)
          const Color(0xFF8B4513), // saddle brown
          const Color(0xFFD2B48C), // tan
        ];

      case ExplosionType.fire:
        return [
          const Color(0xFFFF4500), // orange-red
          const Color(0xFFFFD700), // gold
          const Color(0xFFFFA500), // orange
        ];

      case ExplosionType.smoke:
        return [
          const Color(0xFF555555), // dark gray
          const Color(0xFFAAAAAA), // light gray
          const Color(0xFF000000), // black
        ];
    }
  }

  void _createParticles() {
    final List<Color> colorValue = _returnColors(explosion);
    if (colorValue.isEmpty) return;

    // Further optimized particle count for better performance
    // Reduced particle counts significantly for smoother gameplay
    final baseCount = explsionSize < 40 ? 3 : (explsionSize < 80 ? 5 : 8);
    final particleCount = baseCount + _random.nextInt(2); // Reduced from 4 to 2
    
    // Pre-calculate colors to avoid repeated lookups
    final particleColors = List.generate(particleCount, (i) {
      return colorValue[_random.nextInt(colorValue.length)]
          .withValues(alpha: .5 + _random.nextDouble() * 0.3); // Reduced alpha variation
    });

    final movingParticles = ParticleSystemComponent(
      position: size / 2,
      particle: Particle.generate(
        count: particleCount,
        lifespan: 0.4 + _random.nextDouble() * 0.3, // Reduced lifespan range
        generator: (index) {
          final speed = explsionSize * (0.8 + _random.nextDouble() * 0.4); // Reduced speed variation
          return MovingParticle(
            to: Vector2(
              (_random.nextDouble() * 2 - 1) * speed,
              (_random.nextDouble() * 2 - 1) * speed,
            ),
            child: CircleParticle(
              paint: Paint()..color = particleColors[index],
              radius: explsionSize * (0.06 + _random.nextDouble() * 0.08), // Reduced radius variation
            ),
          );
        },
      ),
    );

    add(movingParticles);
  }

  
}
