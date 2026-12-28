import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import '../../service/hive_service.dart';

/// A local effect. Pausing this player never stops a reminder or a guide.
class CareSound {
  CareSound.bite() : _file = 'care_bite', _loop = false;
  CareSound.shower() : _file = 'care_shower', _loop = true;
  CareSound.giggle() : _file = 'care_giggle', _loop = false;
  CareSound.sigh() : _file = 'care_sigh', _loop = false;

  static String get _muteKey => HivService.activityKey('careMuted');
  static bool get muted => HivService.getBool(_muteKey);
  static set muted(bool value) => HivService.setBool(_muteKey, value);

  final String _file;
  final bool _loop;
  AudioPlayer? _player;
  Future<void>? _loading;
  int _request = 0;
  bool _active = false;
  bool _disposed = false;
  bool _ready = false;

  void prepare() {
    // These are the targets with a just_audio backend in this project.
    if (!kIsWeb &&
        !(Platform.isAndroid || Platform.isIOS || Platform.isMacOS)) {
      return;
    }
    if (!_disposed) _loading ??= _load();
  }

  Future<void> _load() async {
    try {
      final player = _player = AudioPlayer();
      await player.setAsset('assets/sounds/$_file.wav');
      if (_disposed) return;
      await player.setVolume(_loop ? .54 : .7);
      if (_loop && !_disposed) await player.setLoopMode(LoopMode.one);
      _ready = !_disposed;
    } catch (error) {
      debugPrint('Care sound unavailable ($_file): $error');
    }
  }

  Future<void> play() async {
    if (_disposed || _active || muted) return;
    _active = true;
    final request = ++_request;
    prepare();
    await _loading;
    final player = _player;
    try {
      if (!_ready || player == null || request != _request || muted) return;
      await player.seek(Duration.zero);
      if (request == _request) await player.play();
    } catch (error) {
      debugPrint('Care sound interrupted: $error');
    } finally {
      if (request == _request) _active = false;
    }
  }

  Future<void> stop() async {
    if (!_active) return;
    _active = false;
    ++_request;
    try {
      await _player?.pause();
    } catch (error) {
      debugPrint('Care sound stopped: $error');
    }
  }

  void dispose() {
    _disposed = true;
    ++_request;
    unawaited(_player?.dispose());
  }
}

/// Short reactions only. A tap during a laugh shouldn't restart it.
class MoodSounds {
  final _giggle = CareSound.giggle();
  final _sigh = CareSound.sigh();

  void react({required bool happy}) {
    final sound = happy ? _giggle : _sigh;
    (happy ? _sigh : _giggle).stop();
    sound.play();
  }

  void stop() {
    _giggle.stop();
    _sigh.stop();
  }

  void dispose() {
    _giggle.dispose();
    _sigh.dispose();
  }
}
