import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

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
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}${Platform.pathSeparator}$fileName');
    final reference = _storage.refFromURL(url);
    await reference.writeToFile(file);
    return file.path;
  }

  Future<void> dispose() => _player.dispose();
}
