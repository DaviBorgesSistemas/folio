import 'package:flutter/material.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/shared/widgets/primary_button.dart';

class ScanErrorView extends StatelessWidget {
  const ScanErrorView({
    super.key,
    required this.isPermissionDenied,
    required this.onBack,
    required this.onOpenPermission,
  });

  final bool isPermissionDenied;
  final VoidCallback onBack;
  final VoidCallback onOpenPermission;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isPermissionDenied
              ? 'Permissão necessária'
              : 'Não foi possível ler seu celular',
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          isPermissionDenied
              ? 'O acesso aos arquivos foi negado. Permita o acesso para o Folio listar as pastas.'
              : 'Algo deu errado ao ler os arquivos do aparelho.',
          style: const TextStyle(fontSize: 16, color: AppColors.muted),
        ),
        const SizedBox(height: 20),
        PrimaryButton(
          label: isPermissionDenied ? 'Permitir acesso' : 'Voltar',
          onPressed: isPermissionDenied ? onOpenPermission : onBack,
        ),
      ],
    );
  }
}
