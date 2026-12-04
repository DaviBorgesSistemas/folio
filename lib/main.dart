import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:folio/app.dart';
import 'package:folio/core/di/service_locator.dart';
import 'package:folio/core/utils/app_orientation.dart';

const _transparentEdgeToEdgeOverlay = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarContrastEnforced: true,
  statusBarIconBrightness: Brightness.light,
  systemNavigationBarIconBrightness: Brightness.light,
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await setupLocator();
  AppOrientation.lockPortrait();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(_transparentEdgeToEdgeOverlay);
  runApp(const FolioApp());
}
