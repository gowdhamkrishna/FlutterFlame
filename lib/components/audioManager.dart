import 'dart:async';
import 'package:flame/components.dart';
import 'package:flame_audio/flame_audio.dart';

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

  @override
  FutureOr<void> onLoad() async {
    await FlameAudio.bgm.initialize();
    
    // Preload all sound effects
    await FlameAudio.audioCache.loadAll(
      soundEffects.map((s) => '$s.ogg').toList(),
    );

    return super.onLoad();
  }

  void playMusic() {
    if (musicEnabled) {
      FlameAudio.bgm.play('music.ogg');
    }
  }

  // Limit concurrent sounds to prevent audio issues on low-end devices
  static int _activeSounds = 0;
  static const int _maxConcurrentSounds = 3;
  
  void playSound(String sound) {
    if (!soundEnabled) return;
    
    // Limit concurrent sounds to prevent audio system overload
    if (_activeSounds >= _maxConcurrentSounds) return;
    
    _activeSounds++;
    FlameAudio.play('$sound.ogg').then((_) {
      _activeSounds = (_activeSounds - 1).clamp(0, _maxConcurrentSounds);
    }).catchError((_) {
      _activeSounds = (_activeSounds - 1).clamp(0, _maxConcurrentSounds);
    });
  }

  @override
  void onRemove() {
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
