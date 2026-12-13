import 'dart:io';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

bool _initialized = false;

/// Initializes `sqflite_common_ffi` on desktop platforms (Windows & Linux)
/// where the native `sqflite` plugin does not register a default factory.
void initializeLocalDatabaseFactory() {
  if (_initialized) return;
  if (Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  _initialized = true;
}
