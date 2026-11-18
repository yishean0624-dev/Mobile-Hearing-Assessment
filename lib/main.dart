import 'package:flutter/widgets.dart';

import 'app/app.dart';
import 'core/storage/storage_manager.dart';
import 'core/services/developer_settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await StorageManager.init();
  await DeveloperSettings.load();
  runApp(const HearingTestApp());
}
