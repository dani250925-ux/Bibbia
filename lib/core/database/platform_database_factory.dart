import 'package:sqflite_common/sqlite_api.dart';

import 'platform_database_factory_native.dart'
    if (dart.library.js_interop) 'platform_database_factory_web.dart' as impl;

DatabaseFactory get platformDatabaseFactory => impl.databaseFactory;
