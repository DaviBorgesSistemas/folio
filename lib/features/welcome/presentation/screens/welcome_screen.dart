import 'package:flutter/material.dart';
import 'package:folio/core/navigation/fade_route.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/features/permission/presentation/screens/permission_access_screen.dart';
import 'package:folio/features/welcome/presentation/widgets/found_images_tile.dart';
import 'package:folio/shared/widgets/app_snack_bar.dart';
import 'package:folio/shared/widgets/folio_app_bar.dart';
import 'package:folio/shared/widgets/primary_button.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  void _openPermissionScreen(BuildContext context) {
    Navigator.of(
      context,
    ).pushReplacement(FadeRoute(const PermissionAccessScreen()));
  }

  void _warnAccessIsRequired(BuildContext context) {
    AppSnackBar.show(
      context,
      'Sem acesso às fotos, o Folio não consegue listar as pastas',
      type: AppSnackBarType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const FolioAppBar(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FoundImagesTile(),
          const Spacer(),
          const _ScreenPadding(
            child: Text(
              'Suas fotos,\nseparadas por pasta',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.93,
                color: AppColors.text,
              ),
            ),
          ),
          const SizedBox(height: 10),
          const _ScreenPadding(
            child: Text(
              'O Folio lê as imagens do seu celular e mostra cada pasta em um só lugar.',
              style: TextStyle(fontSize: 16, color: AppColors.muted),
            ),
          ),
          const SizedBox(height: 24),
          const _ScreenPadding(
            child: Column(
              spacing: 12,
              children: [
                _Benefit('Encontra todas as pastas com imagens'),
                _Benefit('Mostra quantas imagens há em cada uma'),
                _Benefit('Não apaga nem move nada sem você pedir'),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _ScreenPadding(
            child: PrimaryButton(
              label: 'Permitir acesso às fotos',
              icon: Icons.photo_library_outlined,
              onPressed: () => _openPermissionScreen(context),
            ),
          ),
          const SizedBox(height: 8),
          PrimaryButton.transparent(
            label: 'Agora não',
            onPressed: () => _warnAccessIsRequired(context),
          ),
          const SizedBox(height: 56),
        ],
      ),
    );
  }
}

class _ScreenPadding extends StatelessWidget {
  const _ScreenPadding({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: child,
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 12,
      children: [
        Container(
          height: 20,
          width: 20,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.accent.withValues(alpha: 0.15),
          ),
          child: const Icon(Icons.check, size: 12, color: AppColors.accent),
        ),
        Text(
          title,
          style: const TextStyle(fontSize: 16, color: AppColors.text),
        ),
      ],
    );
  }
}
