import 'package:flutter/material.dart';

import 'folders_controller.dart';
import 'widgets/sort_selector.dart';
import 'widgets/tile_folder.dart';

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
      // Cabeçalho + filtro ficam FORA da rolagem. Assim a lista termina
      // exatamente embaixo deles, e nada passa por baixo (o fundo é
      // transparente, então um header "pinned" deixaria ver a lista).
      body: Column( 
        children: [
          SortSelector(controller),
          Expanded(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  sliver: SliverGrid.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          mainAxisExtent: 225,
                        ),
                    itemCount: 10,
                    itemBuilder: (context, index) {
                      return TileFolder();
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
