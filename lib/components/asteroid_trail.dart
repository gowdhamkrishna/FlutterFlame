import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

class AsteroidTrail extends PositionComponent {
  final double trailLength;
  Color _trailColor;
  final Random _random = Random();
  double _lifeTime = 0.0;
  static const double _maxLife = 0.4;

  AsteroidTrail({
    required super.position,
    this.trailLength = 30.0,
    Color? trailColor,
  }) : _trailColor = trailColor ?? const Color(0x88FFFFFF),
        super(size: Vector2.all(10), anchor: Anchor.center);

  @override
  void render(Canvas canvas) {
    // Draw a simple trailing effect
    final paint = Paint()
      ..style = PaintingStyle.fill;

    // Draw multiple particles for trail effect
    final alpha = 1.0 - (_lifeTime / _maxLife);
    for (var i = 0; i < 3; i++) {
      final offset = Vector2(
        (_random.nextDouble() - 0.5) * 4,
        (_random.nextDouble() - 0.5) * 4,
      );
      paint.color = _trailColor.withValues(alpha: alpha * (0.6 - i * 0.2));
      canvas.drawCircle(
        (position + offset).toOffset(),
        2.0 - i * 0.5,
        paint,
      );
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _lifeTime += dt;
    
    // Remove when lifetime expires
    if (_lifeTime >= _maxLife) {
      removeFromParent();
    }
  }
}
