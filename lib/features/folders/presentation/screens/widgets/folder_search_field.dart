import 'package:flutter/material.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/features/folders/presentation/screens/folders_controller.dart';
import 'package:folio/shared/widgets/glass.dart';

class FolderSearchField extends StatefulWidget {
  const FolderSearchField(this.controller, {super.key});

  final FoldersController controller;

  @override
  State<FolderSearchField> createState() => _FolderSearchFieldState();
}

class _FolderSearchFieldState extends State<FolderSearchField> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _clearOrClose() {
    if (_text.text.isEmpty) {
      widget.controller.closeSearch();
      return;
    }
    _text.clear();
    widget.controller.setQuery('');
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      child: SizedBox(
        height: 48,
        child: GlassBox(
          radius: 24,
          child: Row(
            children: [
              const SizedBox(width: 20),
              Expanded(
                child: TextField(
                  controller: _text,
                  autofocus: true,
                  onChanged: widget.controller.setQuery,
                  keyboardType: TextInputType.text,
                  textInputAction: TextInputAction.search,
                  style: const TextStyle(fontSize: 16, color: AppColors.text),
                  cursorColor: AppColors.accent,
                  decoration: const InputDecoration(
                    hintText: 'Buscar pasta',
                    hintStyle: TextStyle(color: AppColors.muted),
                    border: InputBorder.none,
                    isCollapsed: true,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Limpar busca',
                icon: const Icon(Icons.close, color: AppColors.muted),
                onPressed: _clearOrClose,
              ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }
}
