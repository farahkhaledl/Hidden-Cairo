import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:sqflite/sqflite.dart' show databaseFactory;
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'app.dart';
import 'core/errors/error_handler.dart';
import 'services/supabase_service.dart';

void main() {
  ErrorHandler.runGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    ErrorHandler.registerGlobalHandlers();

    // sqflite works on Android/iOS out of the box. In the browser it needs
    // the web version (files in web/: sqflite_sw.js, sqlite3.wasm).
    if (kIsWeb) databaseFactory = databaseFactoryFfiWeb;

    await SupabaseService.instance.initialize();

    runApp(const HiddenCairoApp());
  });
}
