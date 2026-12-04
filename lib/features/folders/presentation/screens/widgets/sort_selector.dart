import 'package:flutter/material.dart';
import 'package:folio/features/folders/presentation/screens/folders_controller.dart';
import 'package:folio/features/folders/presentation/screens/widgets/header_folders.dart';

class SortSelector extends StatelessWidget {
  const SortSelector(this.controller, {super.key});

  final FoldersController controller;

  @override
  Widget build(BuildContext context) => HeaderFolders(controller);
}
