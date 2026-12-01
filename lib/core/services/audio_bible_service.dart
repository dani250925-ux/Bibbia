import 'package:firebase_storage/firebase_storage.dart';
import 'package:just_audio/just_audio.dart';

import 'audio_download_stub.dart' if (dart.library.io) 'audio_download_io.dart'
    as download;

class AudioBibleService {
  AudioBibleService(this._storage, this._player);

  final FirebaseStorage _storage;
  final AudioPlayer _player;

  AudioPlayer get player => _player;

  Future<void> play(String url) async {
    await _player.setUrl(url);
    await _player.play();
  }

  Future<void> playOffline(String path) async {
    await _player.setFilePath(path);
    await _player.play();
  }

  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  Future<String> downloadForOffline(String url, String fileName) async {
    return download.downloadAudioFile(_storage.refFromURL(url), fileName);
  }

  Future<void> dispose() => _player.dispose();
}
