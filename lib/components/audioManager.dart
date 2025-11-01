import 'dart:async';
import 'dart:io' show Platform;
import 'package:flame/components.dart';
import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/services.dart';
import 'package:soundpool/soundpool.dart';

class AudioManager extends Component {
  bool musicEnabled = true;
  bool soundEnabled = true;

  final List<String> soundEffects = [
    'click',
    'collect',
    'explode1',
    'explode2',
    'fire',
    'hit',
    'laser',
    'start',
  ];

  Soundpool? _sound;
  final Map<String, int> _soundId = {};

  bool get _useSoundpool =>
      Platform.isAndroid || Platform.isIOS || Platform.isMacOS;

  @override
  FutureOr<void> onLoad() async {
    await FlameAudio.bgm.initialize();

    if (_useSoundpool) {
      _sound = Soundpool.fromOptions(
        options: const SoundpoolOptions(maxStreams: 10),
      );
      for (final sound in soundEffects) {
        final data = await rootBundle.load('assets/audio/$sound.ogg');
        _soundId[sound] = await _sound!.load(data);
      }
    } else {
      // Preload for FlameAudio fallback
      await FlameAudio.audioCache.loadAll(
        soundEffects.map((s) => '$s.ogg').toList(),
      );
    }

    return super.onLoad();
  }

  void playMusic() {
    if (musicEnabled) {
      FlameAudio.bgm.play('music.ogg');
    }
  }

  void playSound(String sound) {
    if (!soundEnabled) return;

    if (_useSoundpool && _soundId.containsKey(sound)) {
      _sound?.play(_soundId[sound]!);
    } else {
      FlameAudio.play('$sound.ogg');
    }
  }

  @override
  void onRemove() {
    _sound?.release();
    super.onRemove();
  }

  void toggleMusic(){
    musicEnabled=!musicEnabled;
    if(musicEnabled){
    playMusic();
    }else{
      FlameAudio.bgm.stop();
    }

  }
}
