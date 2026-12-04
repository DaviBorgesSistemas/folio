import 'package:flutter/material.dart';
import 'package:folio/core/di/service_locator.dart';
import 'package:folio/core/logging/app_log.dart';
import 'package:folio/core/navigation/fade_route.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/features/settings/data/app_settings.dart';
import 'package:folio/shared/widgets/folio_snackbar.dart';
import 'package:folio/shared/widgets/glass.dart';
import 'package:share_plus/share_plus.dart';

/// Abre as definições. Se a opção do WhatsApp mudou, [onWhatsAppChanged]
/// roda ao voltar (a lista de pastas precisa ser lida de novo).
Future<void> openSettings(
  BuildContext context, {
  Future<void> Function()? onWhatsAppChanged,
}) async {
  final showWhatsApp = getIt<AppSettings>().showWhatsApp;
  final before = showWhatsApp.value;
  await Navigator.of(context).push(FadeRoute(const SettingsScreen()));
  if (showWhatsApp.value != before) await onWhatsAppChanged?.call();
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = getIt<AppSettings>();
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: const Text(
          'Definições',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          24 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          GlassBox(
            radius: 28,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                ValueListenableBuilder<ThemeMode>(
                  valueListenable: settings.themeMode,
                  builder: (context, mode, _) => _SettingTile(
                    icon: Icons.contrast,
                    title: 'Tema',
                    subtitle: _themeLabel(mode),
                    trailing: Icon(Icons.chevron_right, color: AppColors.muted),
                    onTap: () => _pickTheme(context, settings),
                  ),
                ),
                _SwitchTile(
                  icon: Icons.play_arrow_outlined,
                  title: 'Reproduzir vídeos automaticamente',
                  notifier: settings.autoplayVideos,
                  onChanged: settings.setAutoplayVideos,
                ),
                _SwitchTile(
                  icon: Icons.chat_outlined,
                  title: 'Mostrar mídia baixada auto pelo WhatsApp',
                  subtitle: 'Sem stickers/status incluídos',
                  notifier: settings.showWhatsApp,
                  onChanged: settings.setShowWhatsApp,
                ),
                _SwitchTile(
                  icon: Icons.delete_outline,
                  title: 'Mover para a Lixeira',
                  subtitle: 'Arquivos podem ser restaurados da Lixeira',
                  notifier: settings.moveToTrash,
                  onChanged: settings.setMoveToTrash,
                ),
                _SettingTile(
                  icon: Icons.bug_report_outlined,
                  title: 'Enviar registro de erros',
                  subtitle: 'Fica só no aparelho; você escolhe se compartilha',
                  trailing: Icon(Icons.chevron_right, color: AppColors.muted),
                  onTap: () => _shareLog(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _shareLog(BuildContext context) async {
    final file = await AppLog.exportFile();
    if (!context.mounted) return;
    if (file == null) {
      showFolioSnackBar(context, 'Nenhum erro registrado');
      return;
    }
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        subject: 'Registro de erros do Folio',
      ),
    );
  }

  static String _themeLabel(ThemeMode mode) => switch (mode) {
    ThemeMode.system => 'Seguir sistema',
    ThemeMode.light => 'Clara',
    ThemeMode.dark => 'Escura',
  };

  Future<void> _pickTheme(BuildContext context, AppSettings settings) async {
    final picked = await showModalBottomSheet<ThemeMode>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => GlassBox(
        radius: 28,
        tint: AppColors.glassBarTint,
        padding: EdgeInsets.fromLTRB(
          24,
          28,
          24,
          16 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Escolha o tema do app',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            for (final mode in ThemeMode.values)
              _ThemeOption(
                label: _themeLabel(mode),
                selected: mode == settings.themeMode.value,
                onTap: () => Navigator.of(context).pop(mode),
              ),
          ],
        ),
      ),
    );
    if (picked != null) settings.setThemeMode(picked);
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 60,
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: selected ? AppColors.accent : AppColors.text,
                ),
              ),
            ),
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? AppColors.accent : null,
                border: selected
                    ? null
                    : Border.all(color: AppColors.line, width: 2),
              ),
              child: selected
                  ? Icon(Icons.check, size: 20, color: AppColors.onAccent)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingTile extends StatelessWidget {
  const _SettingTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 72),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Row(
            spacing: 20,
            children: [
              Icon(icon, size: 26, color: AppColors.text),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: TextStyle(fontSize: 14, color: AppColors.muted),
                      ),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.icon,
    required this.title,
    required this.notifier,
    required this.onChanged,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final ValueNotifier<bool> notifier;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: notifier,
      builder: (context, value, _) => _SettingTile(
        icon: icon,
        title: title,
        subtitle: subtitle,
        onTap: () => onChanged(!value),
        trailing: Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: AppColors.onAccent,
          activeTrackColor: AppColors.accent,
          inactiveThumbColor: AppColors.muted,
          inactiveTrackColor: AppColors.surface2,
          trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
        ),
      ),
    );
  }
}
