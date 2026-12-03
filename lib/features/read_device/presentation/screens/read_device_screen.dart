import 'package:flutter/material.dart';
import 'package:folio/features/read_device/domain/usecases/scan_device.dart';
import 'package:folio/features/onboarding/domain/repositories/onboarding_repository.dart';
import 'package:folio/core/di/service_locator.dart';
import 'package:folio/features/read_device/presentation/controllers/read_device_controller.dart';
import 'package:folio/features/read_device/presentation/widgets/scan_error_view.dart';
import 'package:folio/features/read_device/presentation/widgets/scan_folder_list.dart';
import 'package:folio/features/read_device/presentation/widgets/scan_header.dart';
import 'package:folio/features/read_device/presentation/widgets/scan_progress.dart';
import 'package:folio/shared/widgets/primary_button.dart';

import 'package:folio/core/navigation/fade_route.dart';
import 'package:folio/features/folders/presentation/screens/folders_screen.dart';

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

  Future<void> _openFolders() async {
    // Marca a apresentação como concluída: nas próximas aberturas do app,
    // o usuário vai direto para as pastas.
    await getIt<OnboardingRepository>().complete();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(FadeRoute(const FoldersScreen()));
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
              if (_controller.hasFailed) return ScanErrorView(onBack: _goBack);
              return _buildContent();
            },
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    final state = _controller.state;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        ScanHeader(state: state), // título, total e subtítulo
        const SizedBox(height: 20),
        ScanProgress(state: state),
        const SizedBox(height: 20),
        Expanded(child: ScanFolderList(state: state)),
        const SizedBox(height: 20),
        PrimaryButton(
          label: _controller.isDone ? 'Ver pastas encontradas' : 'Lendo…',
          onPressed: _controller.isDone ? _openFolders : null,
        ),
      ],
    );
  }
}
