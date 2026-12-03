import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:folio/core/assets/app_images.dart';
import 'package:folio/core/di/service_locator.dart';
import 'package:folio/core/navigation/fade_route.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/features/permission/domain/repositories/permission_repository.dart';
import 'package:folio/features/permission/presentation/controllers/permission_access_controller.dart';
import 'package:folio/features/permission/presentation/widgets/dialog_permission_access.dart';
import 'package:folio/features/read_device/presentation/screens/read_device_screen.dart';
import 'package:folio/shared/widgets/glass.dart';
import 'package:folio/shared/widgets/primary_button.dart';

class PermissionAccessScreen extends StatefulWidget {
  const PermissionAccessScreen({super.key});

  @override
  State<PermissionAccessScreen> createState() => _PermissionAccessScreenState();
}

class _PermissionAccessScreenState extends State<PermissionAccessScreen>
    with WidgetsBindingObserver {
  late final PermissionAccessController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PermissionAccessController(getIt<PermissionRepository>());
    WidgetsBinding.instance.addObserver(this);
    _controller.granted.addListener(_openReadDeviceWhenGranted);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.granted.removeListener(_openReadDeviceWhenGranted);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _controller.refresh();
  }

  void _openReadDeviceWhenGranted() {
    if (!_controller.granted.value || !mounted) return;
    Navigator.of(context).pushReplacement(FadeRoute(const ReadDeviceScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) SystemNavigator.pop();
      },
      child: Scaffold(
        body: Padding(
          padding: const EdgeInsets.fromLTRB(24, 64, 24, 24),
          child: Column(
            children: [
              _PermissionStatusCard(granted: _controller.granted),
              const Spacer(),
              _PermissionPitch(controller: _controller),
            ],
          ),
        ),
      ),
    );
  }
}

class _PermissionStatusCard extends StatelessWidget {
  const _PermissionStatusCard({required this.granted});

  final ValueListenable<bool> granted;

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      padding: const EdgeInsets.all(16),
      child: Column(
        spacing: 16,
        children: [
          const Row(
            spacing: 16,
            children: [
              Icon(Icons.arrow_back),
              Text(
                'Permissões',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
            ],
          ),
          Row(
            spacing: 12,
            children: [
              AppSvg.asset(AppSvg.iconTransparent, size: 44),
              const Text(
                'Folio',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
            ],
          ),
          _AllFilesAccessRow(granted: granted),
        ],
      ),
    );
  }
}

class _AllFilesAccessRow extends StatelessWidget {
  const _AllFilesAccessRow({required this.granted});

  final ValueListenable<bool> granted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        spacing: 12,
        children: [
          const Flexible(
            child: Text(
              'Acesso para gerenciar todos os arquivos',
              style: TextStyle(fontSize: 16, color: AppColors.text),
            ),
          ),
          ValueListenableBuilder<bool>(
            valueListenable: granted,
            builder: (context, isGranted, _) =>
                _DisplayOnlySwitch(isOn: isGranted),
          ),
        ],
      ),
    );
  }
}

class _DisplayOnlySwitch extends StatelessWidget {
  const _DisplayOnlySwitch({required this.isOn});

  final bool isOn;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 28,
      padding: const EdgeInsets.all(3),
      alignment: isOn ? Alignment.centerRight : Alignment.centerLeft,
      decoration: BoxDecoration(
        color: isOn ? AppColors.accent : AppColors.muted,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Container(
        width: 22,
        height: 22,
        decoration: const BoxDecoration(
          color: AppColors.onAccent,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

class _PermissionPitch extends StatelessWidget {
  const _PermissionPitch({required this.controller});

  final PermissionAccessController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text(
          'Habilite a permissão de acesso a todos os arquivos para explorar o Folio!',
          style: TextStyle(
            fontSize: 26,
            letterSpacing: -0.78,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'A permissão de Acesso a Todos os Arquivos é necessária para acessar fotos e vídeos no seu dispositivo. Conceda esta permissão ao Folio para assegurar o uso normal do app.',
          style: TextStyle(fontSize: 16, color: AppColors.muted),
        ),
        const SizedBox(height: 20),
        PrimaryButton(
          label: 'Vá agora',
          onPressed: controller.requestPermission,
        ),
        const SizedBox(height: 8),
        PrimaryButton.transparent(
          label: 'Sobre esta permissão',
          onPressed: () => openDialogPermissionAccess(
            context,
            onConfirm: controller.requestPermission,
          ),
        ),
        const SizedBox(height: 56),
      ],
    );
  }
}
