import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

class SoundService {
  static final SoundService _instance = SoundService._internal();
  final AudioPlayer _audioPlayer = AudioPlayer();

  factory SoundService() {
    return _instance;
  }

  SoundService._internal();

  /// Play a sound file
  Future<void> playSound(String soundPath) async {
    try {
      await _audioPlayer.setAsset(soundPath);
      await _audioPlayer.play();
    } catch (e) {
      if (kDebugMode) debugPrint('Error playing sound: $e');
    }
  }

  /// Stop current sound
  Future<void> stopSound() async {
    try {
      await _audioPlayer.stop();
    } catch (e) {
      if (kDebugMode) debugPrint('Error stopping sound: $e');
    }
  }

  /// Set volume (0.0 to 1.0)
  Future<void> setVolume(double volume) async {
    try {
      await _audioPlayer.setVolume(volume.clamp(0.0, 1.0));
    } catch (e) {
      if (kDebugMode) debugPrint('Error setting volume: $e');
    }
  }

  /// Dispose resources
  Future<void> dispose() async {
    try {
      await _audioPlayer.dispose();
    } catch (e) {
      if (kDebugMode) debugPrint('Error disposing AudioPlayer: $e');
    }
  }
}
