import 'package:flutter/material.dart';
import 'package:folio/core/logging/app_log.dart';
import 'package:folio/core/theme/app_colors.dart';

/// Roda [action]; se lançar, mostra [errorMessage] e devolve null.
/// Para operações de arquivo, que podem falhar (espaço, permissão, corrida).
Future<T?> runOrWarn<T>(
  BuildContext context,
  Future<T> Function() action,
  String errorMessage,
) async {
  try {
    return await action();
  } catch (e, s) {
    AppLog.error('folio_snackbar', e, s);
    if (context.mounted) showFolioSnackBar(context, errorMessage);
    return null;
  }
}

/// Como [runOrWarn] para ações sem retorno: devolve `false` se falhou.
Future<bool> tryOrWarn(
  BuildContext context,
  Future<void> Function() action,
  String errorMessage,
) async =>
    await runOrWarn<bool>(context, () async {
      await action();
      return true;
    }, errorMessage) ??
    false;

/// Aviso no padrão do design: pílula de 48px, flutuante, 24px acima da base.
void showFolioSnackBar(
  BuildContext context,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        duration: Duration(seconds: actionLabel == null ? 3 : 5),
        content: Align(
          alignment: Alignment.bottomCenter,
          child: _Pill(
            message: message,
            actionLabel: actionLabel,
            onAction: () {
              messenger.hideCurrentSnackBar();
              onAction?.call();
            },
          ),
        ),
      ),
    );
}

class _Pill extends StatelessWidget {
  const _Pill({required this.message, this.actionLabel, this.onAction});

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: EdgeInsets.only(left: 20, right: actionLabel == null ? 20 : 8),
      decoration: BoxDecoration(
        color: AppColors.text,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x59000000),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: [
          Flexible(
            child: Text(
              message,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.bg,
              ),
            ),
          ),
          if (actionLabel != null)
            InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: onAction,
              child: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0x1F3B3E8F),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  actionLabel!,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF3B3E8F),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
