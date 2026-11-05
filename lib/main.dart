import 'package:flutter/widgets.dart';

import 'app/app.dart';
import 'core/storage/storage_manager.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await StorageManager.init();
  runApp(const HearingTestApp());
}
