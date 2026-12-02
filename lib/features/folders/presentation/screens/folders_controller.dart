import 'package:flutter/material.dart';

enum FoldersFilter { moreImages, az, recent }

class FoldersController {
  final ValueNotifier<FoldersFilter> _filter = ValueNotifier(
    FoldersFilter.moreImages,
  );
  ValueNotifier<FoldersFilter> get filter => _filter;

  void setFilter(FoldersFilter newFilter) {
    _filter.value = newFilter;
  }
}
