import 'package:flutter/widgets.dart';

import 'package:mobile_hearing_app/app/app.dart';
import 'package:mobile_hearing_app/services/storage/storage_manager.dart';
import 'package:mobile_hearing_app/services/developer_settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await StorageManager.init();
  await DeveloperSettings.load();
  runApp(const HearingTestApp());
}
