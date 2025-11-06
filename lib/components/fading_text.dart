import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/material.dart';

class FadingText extends PositionComponent {
  late TextComponent _textComponent;
  final String text;
  final TextPaint textRenderer;
  final Vector2 position;
  final Anchor anchor;
  double _opacity = 1.0;
  double _fadeDuration = 0.3;
  bool _fading = false;

  FadingText({
    required this.text,
    required this.textRenderer,
    required this.position,
    this.anchor = Anchor.center,
  }) : super(position: position, anchor: anchor);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    
    _textComponent = TextComponent(
      text: text,
      textRenderer: textRenderer,
      anchor: anchor,
    );
    add(_textComponent);
  }

  void fadeOut(double duration, {VoidCallback? onComplete}) {
    if (_fading) return;
    _fading = true;
    _fadeDuration = duration;
    
    add(
      OpacityEffect.fadeOut(
        EffectController(duration: duration),
        onComplete: () {
          onComplete?.call();
          removeFromParent();
        },
      ),
    );
  }

  @override
  void update(double dt) {
    super.update(dt);
    // Update text color opacity manually as fallback
    if (_fading && _textComponent.isMounted) {
      _opacity -= dt / _fadeDuration;
      if (_opacity <= 0) {
        removeFromParent();
      } else {
        // Update text color with new opacity
        final style = _textComponent.textRenderer.style;
        final newColor = (style.color ?? Colors.white).withValues(
          alpha: _opacity.clamp(0.0, 1.0),
        );
        _textComponent.textRenderer = TextPaint(
          style: style.copyWith(color: newColor),
        );
      }
    }
  }
}
