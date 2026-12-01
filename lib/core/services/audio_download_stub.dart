import 'package:firebase_storage/firebase_storage.dart';

Future<String> downloadAudioFile(Reference reference, String fileName) {
  throw UnsupportedError(
    'Offline audio downloads are not available in the browser preview.',
  );
}
