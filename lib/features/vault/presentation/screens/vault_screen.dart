import 'package:folio/shared/widgets/pull_to_refresh.dart';
import 'package:flutter/material.dart';
import 'package:folio/core/utils/media_type.dart';
import 'package:folio/core/logging/app_log.dart';
import 'package:folio/core/platform/secure_screen.dart';
import 'package:folio/core/di/service_locator.dart';
import 'package:folio/core/navigation/fade_route.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/core/utils/format.dart';
import 'package:folio/features/folders/domain/entities/library_listener.dart';
import 'package:folio/features/folders/presentation/screens/widgets/photos_loading.dart';
import 'package:folio/features/trash/domain/repositories/trash_repository.dart';
import 'package:folio/features/vault/domain/repositories/vault_repository.dart';
import 'package:folio/features/vault/presentation/screens/vault_pin_screen.dart';
import 'package:folio/features/viewer/presentation/widgets/video_page.dart';
import 'package:folio/features/viewer/presentation/widgets/zoomable_image.dart';
import 'package:folio/shared/media/media_image.dart';
import 'package:folio/shared/widgets/folio_snackbar.dart';
import 'package:folio/shared/widgets/glass.dart';
import 'package:folio/shared/widgets/select_circle.dart';

/// Nome das rotas do Cofre: usado para fechá-las todas ao re-bloquear.
const vaultRouteName = 'vault';

/// Tempo fora do app a partir do qual o Cofre se fecha sozinho.
const vaultRelockAfter = Duration(seconds: 10);

/// Garante que existe um PIN (pede para criar na primeira vez).
/// Devolve `false` se o usuário desistiu.
Future<bool> ensureVaultPin(BuildContext context) async {
  final vault = getIt<VaultRepository>();
  if (await vault.hasPin()) return true;
  if (!context.mounted) return false;
  final created = await Navigator.of(
    context,
  ).push<bool>(FadeRoute(const VaultPinScreen(mode: VaultPinMode.create)));
  return created ?? false;
}

/// Abre o Cofre: cria o PIN na primeira vez; depois pede PIN ou digital.
/// [listener] avisa a biblioteca quando algo volta do cofre para a galeria.
Future<void> openVault(
  BuildContext context, {
  LibraryListener? listener,
}) async {
  final vault = getIt<VaultRepository>();
  final isFirstTime = !await vault.hasPin();
  if (!context.mounted) return;
  final granted = await Navigator.of(context).push<bool>(
    FadeRoute(
      VaultPinScreen(
        mode: isFirstTime ? VaultPinMode.create : VaultPinMode.unlock,
      ),
    ),
  );
  if (granted != true || !context.mounted) return;
  await Navigator.of(
    context,
  ).push(FadeRoute(VaultScreen(listener: listener), name: vaultRouteName));
}

class VaultScreen extends StatefulWidget {
  const VaultScreen({super.key, this.listener, this.vault});

  final LibraryListener? listener;

  /// Para testes; por padrão usa o repositório registrado.
  final VaultRepository? vault;

  @override
  State<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends State<VaultScreen> with WidgetsBindingObserver {
  late final _vault = widget.vault ?? getIt<VaultRepository>();
  DateTime? _leftAt;
  List<TrashEntry>? _entries;
  Set<String>? _selected;

  bool get _isSelecting => _selected != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SecureScreen.set(true);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    SecureScreen.set(false);
    // Miniaturas decodificadas do Cofre não podem sobrar na memória.
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    super.dispose();
  }

  /// Saiu do app por mais que [vaultRelockAfter]: fecha o Cofre e exige o PIN
  /// de novo.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _leftAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final left = _leftAt;
      _leftAt = null;
      if (left != null &&
          DateTime.now().difference(left) >= vaultRelockAfter &&
          mounted) {
        Navigator.of(
          context,
        ).popUntil((r) => r.settings.name != vaultRouteName);
      }
    }
  }

  Future<void> _load() async {
    List<TrashEntry> entries;
    try {
      entries = await _vault.list();
    } catch (e, s) {
      AppLog.error('vault_screen', e, s);
      entries = const [];
      if (mounted) showFolioSnackBar(context, 'Não foi possível abrir o Cofre');
    }
    if (!mounted) return;
    setState(() {
      _entries = entries;
      _selected = null;
    });
  }

  void _toggle(String path) {
    final selected = _selected;
    if (selected == null) return;
    setState(() {
      if (!selected.remove(path)) selected.add(path);
    });
  }

  Future<void> _unlock(List<TrashEntry> entries) async {
    if (entries.isEmpty) return;
    try {
      await _vault.unlock(entries);
    } catch (e, s) {
      AppLog.error('vault_screen', e, s);
      if (mounted) {
        showFolioSnackBar(context, 'Não foi possível desbloquear');
      }
      return;
    }
    widget.listener?.onRestored?.call([
      for (final entry in entries) entry.originalPath,
    ]);
    await _load();
    if (!mounted) return;
    final n = entries.length;
    showFolioSnackBar(
      context,
      n == 1 ? 'Imagem desbloqueada' : '$n imagens desbloqueadas',
    );
  }

  void _open(List<TrashEntry> entries, int index) {
    Navigator.of(context).push(
      FadeRoute(
        _VaultViewer(entries: entries, initialIndex: index),
        name: vaultRouteName,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final entries = _entries;
    final count = entries?.length ?? 0;
    return PopScope(
      canPop: !_isSelecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _selected = null);
      },
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 64,
          leading: _isSelecting
              ? IconButton(
                  tooltip: 'Sair da seleção',
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() => _selected = null),
                )
              : null,
          title: _isSelecting
              ? Text(
                  '${_selected!.length} ${pluralize(_selected!.length, 'selecionada', 'selecionadas')}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Cofre',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (entries != null)
                      Text(
                        '${formatCount(count)} ${pluralize(count, 'imagem', 'imagens')}',
                        style: TextStyle(fontSize: 13, color: AppColors.muted),
                      ),
                  ],
                ),
          actions: [
            if (_isSelecting)
              IconButton(
                tooltip: 'Selecionar tudo',
                icon: const Icon(Icons.select_all),
                onPressed: () => setState(() {
                  final selected = _selected!;
                  if (selected.length == count) {
                    selected.clear();
                  } else {
                    selected.addAll([for (final e in entries!) e.trashPath]);
                  }
                }),
              ),
            const SizedBox(width: 8),
          ],
        ),
        body: entries == null
            ? const PhotosLoading()
            : entries.isEmpty
            ? PullToRefresh(
                onRefresh: _load,
                child: const PullableMessage(child: _EmptyVault()),
              )
            : Stack(
                children: [
                  PullToRefresh(
                    enabled: !_isSelecting,
                    onRefresh: _load,
                    child: GridView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        8,
                        4,
                        8,
                        (_isSelecting ? 96 : 24) +
                            MediaQuery.viewPaddingOf(context).bottom,
                      ),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 4,
                            crossAxisSpacing: 4,
                          ),
                      itemCount: entries.length,
                      itemBuilder: (context, index) {
                        final entry = entries[index];
                        final isSelected =
                            _selected?.contains(entry.trashPath) ?? false;
                        return GestureDetector(
                          onTap: () => _isSelecting
                              ? _toggle(entry.trashPath)
                              : _open(entries, index),
                          onLongPress: () {
                            if (!_isSelecting) {
                              setState(() => _selected = {entry.trashPath});
                            }
                          },
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Opacity(
                                  opacity: isSelected ? 0.6 : 1,
                                  child: Image(
                                    image: mediaImage(
                                      entry.trashPath,
                                      cacheWidth: 360,
                                      persist: false,
                                    ),
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) =>
                                        ColoredBox(color: AppColors.surface2),
                                  ),
                                ),
                                if (isVideoPath(entry.trashPath))
                                  const Positioned(
                                    right: 6,
                                    bottom: 6,
                                    child: Icon(
                                      Icons.play_circle_fill,
                                      size: 22,
                                      color: Colors.white,
                                    ),
                                  ),
                                if (_isSelecting)
                                  Positioned(
                                    left: 8,
                                    top: 8,
                                    child: SelectCircle(isSelected),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  if (_isSelecting)
                    Positioned(
                      left: 14,
                      right: 14,
                      bottom: 14,
                      child: _UnlockBar(
                        enabled: _selected!.isNotEmpty,
                        onUnlock: () => _unlock([
                          for (final e in entries)
                            if (_selected!.contains(e.trashPath)) e,
                        ]),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _UnlockBar extends StatelessWidget {
  const _UnlockBar({required this.enabled, required this.onUnlock});

  final bool enabled;
  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 68,
      child: GlassBox(
        tint: AppColors.glassBarTint,
        child: InkWell(
          onTap: enabled ? onUnlock : null,
          child: Opacity(
            opacity: enabled ? 1 : 0.45,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 4,
              children: [
                Icon(Icons.lock_open_outlined, color: AppColors.text),
                Text(
                  'Desbloquear',
                  style: TextStyle(fontSize: 11, color: AppColors.text),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyVault extends StatelessWidget {
  const _EmptyVault();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_outline, size: 48, color: AppColors.accent),
            const SizedBox(height: 16),
            const Text(
              'O Cofre está vazio',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              'Use "Bloquear" ao abrir uma imagem para escondê-la aqui. '
              'Desinstalar o app apaga os arquivos do Cofre.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

/// Visualizador simples do Cofre: só ver, sem ações que mexam nos arquivos.
class _VaultViewer extends StatefulWidget {
  const _VaultViewer({required this.entries, required this.initialIndex});

  final List<TrashEntry> entries;
  final int initialIndex;

  @override
  State<_VaultViewer> createState() => _VaultViewerState();
}

class _VaultViewerState extends State<_VaultViewer> {
  late final _pages = PageController(initialPage: widget.initialIndex);
  late var _index = widget.initialIndex;
  var _isZoomed = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entries = widget.entries;
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0B),
      appBar: AppBar(
        foregroundColor: Colors.white,
        title: Text(
          '${_index + 1} de ${entries.length}',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      body: PageView.builder(
        controller: _pages,
        physics: _isZoomed ? const NeverScrollableScrollPhysics() : null,
        itemCount: entries.length,
        onPageChanged: (i) => setState(() {
          _index = i;
          _isZoomed = false;
        }),
        itemBuilder: (context, i) {
          final path = entries[i].trashPath;
          return isVideoPath(path)
              ? VideoPage(
                  key: ValueKey(path),
                  path: path,
                  isActive: i == _index,
                )
              : ZoomableImage(
                  key: ValueKey(path),
                  path: path,
                  heroTag: 'vault:$path',
                  onZoomChanged: (zoomed) {
                    if (i == _index && zoomed != _isZoomed) {
                      setState(() => _isZoomed = zoomed);
                    }
                  },
                );
        },
      ),
    );
  }
}
