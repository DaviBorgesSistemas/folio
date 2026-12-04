import 'package:flutter/material.dart';
import 'package:folio/shared/media/media_image.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/core/utils/format.dart';
import 'package:folio/features/folder_images/data/image_file_operations.dart';
import 'package:folio/features/read_device/domain/entities/scan_models.dart';
import 'package:folio/shared/widgets/glass.dart';

/// Escolhe a pasta de destino para copiar ou mover. "Crie um novo álbum"
/// devolve uma pasta ainda inexistente (criada ao copiar/mover).
Future<ScanRow?> showDestinationSheet(
  BuildContext context, {
  required String title,
  required List<ScanRow> folders,
}) {
  final root = _picturesRoot(folders);
  final nameCount = <String, int>{};
  for (final folder in folders) {
    final key = folder.name.toLowerCase();
    nameCount[key] = (nameCount[key] ?? 0) + 1;
  }
  return showModalBottomSheet<ScanRow>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      child: GlassBox(
        radius: 28,
        tint: AppColors.glassBarTint,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fechar',
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: EdgeInsets.fromLTRB(
                  24,
                  4,
                  24,
                  16 + MediaQuery.viewPaddingOf(context).bottom,
                ),
                children: [
                  _DestinationRow(
                    name: 'Crie um novo álbum',
                    onTap: () async {
                      final name = await showNameDialog(
                        context,
                        title: 'Novo álbum',
                      );
                      if (name == null || !context.mounted) return;
                      Navigator.of(context).pop(
                        ScanRow(
                          name: name,
                          path: '$root/$name',
                          count: 0,
                          isDone: true,
                        ),
                      );
                    },
                  ),
                  for (final folder in folders)
                    _DestinationRow(
                      name: folder.name,
                      // Pastas com o mesmo nome (ex.: DCIM/WhatsApp e
                      // Pictures/WhatsApp) mostram onde ficam.
                      location: nameCount[folder.name.toLowerCase()]! > 1
                          ? folderLocation(folder.path)
                          : null,
                      count: folder.count,
                      cover: folder.covers.firstOrNull,
                      onTap: () => Navigator.of(context).pop(folder),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Caminho da pasta pai sem a raiz do armazenamento (ex.: "DCIM").
String folderLocation(String path) {
  final parent = path.substring(0, path.lastIndexOf('/'));
  const root = '/storage/emulated/0';
  final relative = parent.startsWith(root)
      ? parent.substring(root.length)
      : parent;
  return relative.isEmpty ? 'Armazenamento interno' : relative.substring(1);
}

/// Pasta "Pictures" do armazenamento, deduzida das pastas já existentes.
String _picturesRoot(List<ScanRow> folders) {
  for (final folder in folders) {
    final i = folder.path.indexOf('/Pictures');
    if (i >= 0) return '${folder.path.substring(0, i)}/Pictures';
  }
  for (final folder in folders) {
    final i = folder.path.indexOf('/storage/emulated/');
    if (i >= 0) {
      final end = folder.path.indexOf('/', i + '/storage/emulated/'.length + 1);
      if (end > 0) return '${folder.path.substring(0, end)}/Pictures';
    }
  }
  return '/storage/emulated/0/Pictures';
}

class _DestinationRow extends StatelessWidget {
  const _DestinationRow({
    required this.name,
    required this.onTap,
    this.count,
    this.cover,
    this.location,
  });

  final String name;
  final String? location;
  final int? count;
  final String? cover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          spacing: 20,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: SizedBox(
                width: 84,
                height: 84,
                child: ColoredBox(
                  color: const Color(0x1AFFFFFF),
                  child: cover != null
                      ? Image(
                          image: mediaImage(cover!, cacheWidth: 200),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              const Icon(Icons.folder_outlined),
                        )
                      : Icon(
                          count == null
                              ? Icons.create_new_folder_outlined
                              : Icons.folder_outlined,
                          size: 36,
                          color: AppColors.muted,
                        ),
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (location != null)
                    Text(
                      location!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: AppColors.muted),
                    ),
                  if (count != null)
                    Text(
                      formatCount(count!),
                      style: TextStyle(fontSize: 16, color: AppColors.muted),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pede o novo nome (sem a extensão). Devolve o nome completo ou null.
Future<String?> showRenameDialog(BuildContext context, String fileName) {
  final dot = fileName.lastIndexOf('.');
  return showNameDialog(
    context,
    title: 'Renomear',
    initial: dot <= 0 ? fileName : fileName.substring(0, dot),
    ext: dot <= 0 ? '' : fileName.substring(dot),
  );
}

/// Diálogo de nome; devolve `nome + ext` ou null se cancelado.
Future<String?> showNameDialog(
  BuildContext context, {
  required String title,
  String initial = '',
  String ext = '',
  String? hint,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) =>
        _NameDialog(title: title, initial: initial, ext: ext, hint: hint),
  );
}

OutlineInputBorder _pillBorder(Color color) => OutlineInputBorder(
  borderRadius: BorderRadius.circular(32),
  borderSide: BorderSide(color: color, width: 2),
);

/// O controller vive no State: é descartado só depois da animação de saída.
class _NameDialog extends StatefulWidget {
  const _NameDialog({
    required this.title,
    required this.initial,
    required this.ext,
    this.hint,
  });

  final String title;
  final String initial;
  final String ext;
  final String? hint;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _controller = TextEditingController(text: widget.initial)
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.initial.length,
    );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? _error;

  void _submit() {
    final text = _controller.text.trim();
    final full = '$text${widget.ext}';
    if (!isValidFileName(text) || !isValidFileName(full)) {
      setState(() => _error = 'Nome inválido: não use / \\ nem deixe vazio');
      return;
    }
    Navigator.of(context).pop(full);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: DecoratedBox(
        // Drop shadow: x0 y10 blur30, preto 35%.
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          boxShadow: const [
            BoxShadow(
              color: Color(0x59000000),
              offset: Offset(0, 10),
              blurRadius: 30,
            ),
          ],
        ),
        // Fill 22232C 62%, stroke branco 14%, blur 44, inner shadow y1 11%.
        child: GlassBox(
          radius: 28,
          tint: const Color(0x9E22232C),
          blur: 44,
          innerHighlight: true,
          highlightColor: const Color(0x1CFFFFFF),
          borderColor: const Color(0x24FFFFFF),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 16,
            children: [
              Text(
                widget.title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              TextField(
                controller: _controller,
                autofocus: true,
                cursorColor: AppColors.accent,
                onSubmitted: (_) => _submit(),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                decoration: InputDecoration(
                  errorText: _error,
                  suffixText: widget.ext,
                  hintText: widget.hint,
                  filled: true,
                  fillColor: const Color(0x1AFFFFFF),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 16,
                  ),
                  border: _pillBorder(Colors.transparent),
                  enabledBorder: _pillBorder(Colors.transparent),
                  focusedBorder: _pillBorder(AppColors.accent),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                spacing: 8,
                children: [
                  _DialogPill(
                    'Cancelar',
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  _DialogPill('OK', primary: true, onTap: _submit),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Intervalo do slideshow": − / valor digitável / +. Devolve os segundos.
Future<int?> showSlideshowIntervalDialog(BuildContext context, int initial) {
  return showDialog<int>(
    context: context,
    builder: (_) => _IntervalDialog(initial),
  );
}

class _IntervalDialog extends StatefulWidget {
  const _IntervalDialog(this.initial);

  final int initial;

  @override
  State<_IntervalDialog> createState() => _IntervalDialogState();
}

class _IntervalDialogState extends State<_IntervalDialog> {
  static const _min = 1;
  static const _max = 60;

  late final _controller = TextEditingController(text: '${widget.initial}');

  int get _value =>
      (int.tryParse(_controller.text) ?? widget.initial).clamp(_min, _max);

  void _set(int value) {
    final v = value.clamp(_min, _max);
    _controller.value = TextEditingValue(
      text: '$v',
      selection: TextSelection.collapsed(offset: '$v'.length),
    );
    setState(() {});
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: GlassBox(
        radius: 28,
        tint: AppColors.glassBarTint,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 24,
          children: [
            const Text(
              'Intervalo do slideshow',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _StepButton(Icons.remove, () => _set(_value - 1)),
                Container(
                  width: 112,
                  height: 56,
                  decoration: BoxDecoration(
                    color: const Color(0x33000000),
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IntrinsicWidth(
                        child: TextField(
                          controller: _controller,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          maxLength: 2,
                          cursorColor: AppColors.accent,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            counterText: '',
                            isCollapsed: true,
                            constraints: BoxConstraints(minWidth: 28),
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        's',
                        style: TextStyle(fontSize: 16, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                _StepButton(Icons.add, () => _set(_value + 1)),
              ],
            ),
            Row(
              spacing: 12,
              children: [
                Expanded(
                  child: _DialogPill(
                    'Cancelar',
                    onTap: () => Navigator.of(context).pop(),
                  ),
                ),
                Expanded(
                  child: _DialogPill(
                    'OK',
                    primary: true,
                    onTap: () => Navigator.of(context).pop(_value),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton(this.icon, this.onTap);

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0x1AFFFFFF),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(width: 44, height: 44, child: Icon(icon)),
      ),
    );
  }
}

class _DialogPill extends StatelessWidget {
  const _DialogPill(this.label, {required this.onTap, this.primary = false});

  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: primary ? AppColors.accent : const Color(0x1AFFFFFF),
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: primary ? AppColors.onAccent : AppColors.text,
            ),
          ),
        ),
      ),
    );
  }
}
