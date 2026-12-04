import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:folio/app.dart';
import 'package:folio/core/di/service_locator.dart';
import 'package:folio/core/logging/app_log.dart';
import 'package:folio/core/utils/app_orientation.dart';
import 'package:folio/features/trash/domain/repositories/trash_repository.dart';
import 'package:folio/shared/media/media_image.dart';

const _transparentEdgeToEdgeOverlay = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarContrastEnforced: true,
  statusBarIconBrightness: Brightness.light,
  systemNavigationBarIconBrightness: Brightness.light,
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppLog.install();
  await setupLocator();
  unawaited(AppOrientation.lockPortrait());
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  SystemChrome.setSystemUIOverlayStyle(_transparentEdgeToEdgeOverlay);
  unawaited(trimThumbnailCache());
  unawaited(
    getIt<TrashRepository>()
        .purgeOlderThan(trashRetention)
        .then<void>((_) {}, onError: (_) {}),
  );
  runApp(const FolioApp());
}
