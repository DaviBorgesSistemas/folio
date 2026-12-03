import 'package:flutter/services.dart';

class AppOrientation {
  static Future<void> lockPortrait() =>
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
}
