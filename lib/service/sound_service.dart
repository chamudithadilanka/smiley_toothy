import 'package:just_audio/just_audio.dart';

class SoundService {
  static final SoundService _instance = SoundService._internal();
  late AudioPlayer _audioPlayer;
  bool _isInitialized = false;

  factory SoundService() {
    return _instance;
  }

  SoundService._internal() {
    _audioPlayer = AudioPlayer();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      _isInitialized = true;
      print('SoundService initialized');
    } catch (e) {
      print('Error initializing AudioPlayer: $e');
    }
  }

  /// Play a sound file
  Future<void> playSound(String soundPath) async {
    try {
      if (!_isInitialized) {
        await _initialize();
      }
      print('Playing sound: $soundPath');
      await _audioPlayer.setAsset(soundPath);
      await _audioPlayer.play();
      print('Sound playing successfully');
    } catch (e) {
      print('Error playing sound: $e');
    }
  }

  /// Stop current sound
  Future<void> stopSound() async {
    try {
      await _audioPlayer.stop();
    } catch (e) {
      print('Error stopping sound: $e');
    }
  }

  /// Set volume (0.0 to 1.0)
  Future<void> setVolume(double volume) async {
    try {
      await _audioPlayer.setVolume(volume.clamp(0.0, 1.0));
    } catch (e) {
      print('Error setting volume: $e');
    }
  }

  /// Dispose resources
  Future<void> dispose() async {
    try {
      await _audioPlayer.dispose();
    } catch (e) {
      print('Error disposing AudioPlayer: $e');
    }
  }
}
