import 'package:flutter/widgets.dart';

import 'app.dart';
import 'core/errors/error_handler.dart';
import 'services/supabase_service.dart';

void main() {
  ErrorHandler.runGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    ErrorHandler.registerGlobalHandlers();

    await SupabaseService.instance.initialize();

    runApp(const HiddenCairoApp());
  });
}
