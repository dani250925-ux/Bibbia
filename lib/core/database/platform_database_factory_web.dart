import 'package:sqflite_common/sqlite_api.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart' as sqflite_ffi_web;

DatabaseFactory get databaseFactory => sqflite_ffi_web.databaseFactoryFfiWeb;
