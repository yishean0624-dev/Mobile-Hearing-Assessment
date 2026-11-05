import 'package:flutter/foundation.dart';

class GlobalSettings {
  static ValueNotifier<String> userName = ValueNotifier("User Name");
  static ValueNotifier<String> userEmail = ValueNotifier("user@example.com");
  static ValueNotifier<String> language = ValueNotifier("English");
}
