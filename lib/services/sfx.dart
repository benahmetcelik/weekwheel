import 'package:audioplayers/audioplayers.dart';

/// The three notification chimes (GDD §7/§8). The same files ship as Android `res/raw` channel
/// sounds and as iOS bundle sounds, so the in-app preview is what the reminder plays.
const kChimes = ['chime_soft', 'chime_bell', 'chime_drop'];

abstract class Sfx {
  Future<void> play(String name);
}

class NoopSfx implements Sfx {
  final played = <String>[];
  @override
  Future<void> play(String name) async => played.add(name);
}

/// Short UI sounds (tick on "Put out", chime preview in Settings). Never blocks the UI.
class AudioSfx implements Sfx {
  final _player = AudioPlayer();
  @override
  Future<void> play(String name) async {
    try {
      await _player.stop();
      await _player.play(AssetSource('audio/$name.wav'));
    } catch (_) {}
  }
}
