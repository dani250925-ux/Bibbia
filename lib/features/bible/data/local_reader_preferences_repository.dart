import '../../../core/database/app_database.dart';
import '../domain/reader_preferences.dart';
import '../domain/reader_preferences_repository.dart';

class LocalReaderPreferencesRepository implements ReaderPreferencesRepository {
  LocalReaderPreferencesRepository(this._database);

  final AppDatabase _database;

  static const _preferenceKey = 'bible_reader';

  @override
  Future<ReaderPreferences> load() async {
    final encoded = await _database.readPreference(_preferenceKey);
    return encoded == null
        ? ReaderPreferences.defaults
        : ReaderPreferences.fromJson(encoded);
  }

  @override
  Future<void> save(ReaderPreferences preferences) =>
      _database.writePreference(_preferenceKey, preferences.toJson());
}
