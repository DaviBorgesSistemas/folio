import 'package:flutter/material.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/features/read_device/domain/entities/scan_models.dart';
import 'package:folio/features/read_device/presentation/widgets/scan_row_tile.dart';
import 'package:folio/shared/widgets/glass.dart';

class ScanFolderList extends StatefulWidget {
  const ScanFolderList({super.key, required this.state});

  final ScanState state;

  @override
  State<ScanFolderList> createState() => _ScanFolderListState();
}

class _ScanFolderListState extends State<ScanFolderList> {
  final _scrollController = ScrollController();

  @override
  void didUpdateWidget(ScanFolderList oldWidget) {
    super.didUpdateWidget(oldWidget);
    final gotNewRow = widget.state.rows.length != oldWidget.state.rows.length;
    if (gotNewRow) _scrollToEndAfterLayout();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToEndAfterLayout() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: GlassBox(
        child: widget.state.isPreparing
            ? const _SearchingFolders()
            : _FoldersWithoutScrollbar(
                rows: widget.state.rows,
                scrollController: _scrollController,
              ),
      ),
    );
  }
}

class _FoldersWithoutScrollbar extends StatelessWidget {
  const _FoldersWithoutScrollbar({
    required this.rows,
    required this.scrollController,
  });

  final List<ScanRow> rows;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: ListView.separated(
        controller: scrollController,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 4),
        itemCount: rows.length,
        itemBuilder: (_, index) => ScanRowTile(row: rows[index]),
        separatorBuilder: (_, _) => Divider(
          height: 1,
          indent: 16,
          endIndent: 16,
          color: Colors.white.withValues(alpha: 0.08),
        ),
      ),
    );
  }
}

class _SearchingFolders extends StatelessWidget {
  const _SearchingFolders();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: [
          SizedBox(
            width: 32,
            height: 32,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: AppColors.accent,
            ),
          ),
          Text(
            'Procurando suas pastas de imagens',
            style: TextStyle(fontSize: 15, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
