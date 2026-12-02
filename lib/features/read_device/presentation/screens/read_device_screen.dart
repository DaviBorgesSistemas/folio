import 'package:flutter/material.dart';
import 'package:folio/features/read_device/domain/usecases/scan_device.dart';
import 'package:folio/features/onboarding/domain/repositories/onboarding_repository.dart';
import 'package:provider/provider.dart';
import 'package:folio/features/read_device/presentation/controllers/read_device_controller.dart';
import 'package:folio/features/read_device/presentation/widgets/scan_error_view.dart';
import 'package:folio/features/read_device/presentation/widgets/scan_folder_list.dart';
import 'package:folio/features/read_device/presentation/widgets/scan_header.dart';
import 'package:folio/features/read_device/presentation/widgets/scan_progress.dart';
import 'package:folio/shared/widgets/primary_button.dart';

import 'package:folio/core/navigation/fade_route.dart';
import 'package:folio/features/folders/presentation/screens/folders_screen.dart';

// EXPLICA: esta tela só MONTA as peças. Cada pedaço visual está num widget
// pequeno em `widgets/`, e os dados vêm do controller. Se quiser mudar o
// visual de algo, vá no widget dele, não aqui.
//
// É StatefulWidget porque precisa criar e destruir o controller junto com a
// tela (initState/dispose). Um StatelessWidget não tem dispose.
class ReadDeviceScreen extends StatefulWidget {
  const ReadDeviceScreen({super.key});

  @override
  State<ReadDeviceScreen> createState() => _ReadDeviceScreenState();
}

class _ReadDeviceScreenState extends State<ReadDeviceScreen> {
  // EXPLICA: criado uma única vez, como campo. Se fosse criado dentro do
  // build, a leitura recomeçaria do zero a cada redesenho da tela.
  late final ReadDeviceController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ReadDeviceController(context.read<ScanDevice>());
  }

  @override
  void dispose() {
    // EXPLICA: libera o controller (e cancela a leitura) ao sair da tela.
    _controller.dispose();
    super.dispose();
  }

  void _goBack() => Navigator.of(context).maybePop();

  Future<void> _openFolders() async {
    // Marca a apresentação como concluída: nas próximas aberturas do app,
    // o usuário vai direto para as pastas.
    await context.read<OnboardingRepository>().complete();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(FadeRoute(const FoldersScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // EXPLICA: SafeArea evita que o conteúdo fique embaixo da barra de
      // status e da barra de navegação do Android.
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          // EXPLICA: ListenableBuilder reconstrói só este trecho quando o
          // controller chama notifyListeners(). O resto da tela não é
          // redesenhado à toa.
          child: ListenableBuilder(
            listenable: _controller,
            builder: (context, _) {
              // EXPLICA: dois "modos" da tela: erro ou conteúdo normal.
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
        ScanProgress(state: state), // barra e porcentagem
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
