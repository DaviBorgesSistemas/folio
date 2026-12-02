import 'package:flutter/material.dart';

import 'folders_controller.dart';
import 'widgets/header_folders.dart';
import 'widgets/sort_selector.dart';

class FoldersScreen extends StatefulWidget {
  const FoldersScreen({super.key});

  @override
  State<FoldersScreen> createState() => _FoldersScreenState();
}

class _FoldersScreenState extends State<FoldersScreen> {
  final controller = FoldersController();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Pastas',
          style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800),
        ),
        centerTitle: false,
        toolbarHeight: 72,
        actions: [
          IconButton(icon: const Icon(Icons.search), onPressed: () {}),
          const SizedBox(width: 8),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: HeaderFolders()),
          SliverToBoxAdapter(child: SizedBox(height: 14)),
          SliverPersistentHeader(
            pinned: true,
            delegate: SortSelectorDelegate(controller),
          ),
        ],
      ),
    );
  }
}
