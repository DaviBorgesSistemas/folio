import 'package:flutter/material.dart';
import 'package:folio/core/theme/app_colors.dart';

/// Puxar a lista para baixo relê o aparelho. Com [enabled] falso o gesto é
/// ignorado (ex.: durante a seleção, para a releitura não mexer no marcado).
class PullToRefresh extends StatelessWidget {
  const PullToRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
    this.enabled = true,
  });

  final Future<void> Function() onRefresh;
  final Widget child;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: AppColors.accent,
      backgroundColor: AppColors.surface2,
      notificationPredicate: (notification) =>
          enabled && defaultScrollNotificationPredicate(notification),
      child: child,
    );
  }
}

/// Centraliza o aviso de lista vazia sem perder o gesto de puxar.
class PullableMessage extends StatelessWidget {
  const PullableMessage({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [SliverFillRemaining(hasScrollBody: false, child: child)],
    );
  }
}
