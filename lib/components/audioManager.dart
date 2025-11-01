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

  void playSound(String sound) {
    if (!soundEnabled) return;
    FlameAudio.play('$sound.ogg');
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
