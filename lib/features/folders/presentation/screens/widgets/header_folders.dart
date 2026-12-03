import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';

class HeaderFolders extends StatelessWidget {
  const HeaderFolders({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 14),
      child: Text(
        '10.917 imagens · 8 pastas',
        style: TextStyle(fontSize: 16, color: AppColors.muted),
      ),
    );
  }
}
