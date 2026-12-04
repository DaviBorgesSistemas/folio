import 'dart:async';

import 'package:flutter/material.dart';
import 'package:folio/core/di/service_locator.dart';
import 'package:folio/core/navigation/fade_route.dart';
import 'package:folio/features/folders/presentation/screens/folders_screen.dart';
import 'package:folio/features/onboarding/domain/repositories/onboarding_repository.dart';
import 'package:folio/features/permission/presentation/screens/permission_access_screen.dart';
import 'package:folio/features/read_device/domain/entities/scan_models.dart';
import 'package:folio/features/read_device/domain/usecases/scan_device.dart';
import 'package:folio/features/read_device/presentation/controllers/read_device_controller.dart';
import 'package:folio/features/read_device/presentation/widgets/scan_error_view.dart';
import 'package:folio/features/read_device/presentation/widgets/scan_folder_list.dart';
import 'package:folio/features/read_device/presentation/widgets/scan_header.dart';
import 'package:folio/features/read_device/presentation/widgets/scan_progress.dart';
import 'package:folio/shared/widgets/primary_button.dart';

class ReadDeviceScreen extends StatefulWidget {
  const ReadDeviceScreen({super.key});

  @override
  State<ReadDeviceScreen> createState() => _ReadDeviceScreenState();
}

class _ReadDeviceScreenState extends State<ReadDeviceScreen> {
  late final ReadDeviceController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ReadDeviceController(getIt<ScanDevice>());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goBack() => Navigator.of(context).maybePop();

  void _openPermission() {
    Navigator.of(
      context,
    ).pushReplacement(FadeRoute(const PermissionAccessScreen()));
  }

  Future<void> _openFolders() async {
    await getIt<OnboardingRepository>().complete();
    if (!mounted) return;
    unawaited(
      Navigator.of(context).pushReplacement(FadeRoute(const FoldersScreen())),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ListenableBuilder(
            listenable: _controller,
            builder: (context, _) {
              if (_controller.hasFailed) {
                return ScanErrorView(
                  isPermissionDenied: _controller.isPermissionDenied,
                  onBack: _goBack,
                  onOpenPermission: _openPermission,
                );
              }
              return _ScanContent(
                state: _controller.state,
                isDone: _controller.isDone,
                onOpenFolders: _openFolders,
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ScanContent extends StatelessWidget {
  const _ScanContent({
    required this.state,
    required this.isDone,
    required this.onOpenFolders,
  });

  final ScanState state;
  final bool isDone;
  final VoidCallback onOpenFolders;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        ScanHeader(state: state),
        const SizedBox(height: 20),
        ScanProgress(state: state),
        const SizedBox(height: 20),
        Expanded(child: ScanFolderList(state: state)),
        const SizedBox(height: 20),
        PrimaryButton(
          label: isDone ? 'Ver pastas encontradas' : 'Lendo…',
          onPressed: isDone ? onOpenFolders : null,
        ),
      ],
    );
  }
}
