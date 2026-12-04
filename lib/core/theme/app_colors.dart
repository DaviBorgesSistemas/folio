import 'package:flutter/material.dart';

/// Paleta do app. Os valores seguem o tema efetivo (claro/escuro), definido
/// por [AppColors.setDark] antes de cada reconstrução da árvore.
class AppColors {
  static bool _dark = true;

  static bool get isDark => _dark;

  static void setDark(bool value) => _dark = value;

  static Color _pick(Color dark, Color light) => _dark ? dark : light;

  static Color get bg =>
      _pick(const Color(0xFF121318), const Color(0xFFE6E5F2));
  static Color get surface =>
      _pick(const Color(0xFF1E1F25), const Color(0xFFFFFFFF));
  static Color get surface2 =>
      _pick(const Color(0xFF292A31), const Color(0xFFEDEDF6));
  static Color get line =>
      _pick(const Color(0xFF44454F), const Color(0xFFC6C5D0));
  static Color get text =>
      _pick(const Color(0xFFE3E1E9), const Color(0xFF1B1B21));
  static Color get muted =>
      _pick(const Color(0xFFC5C5D0), const Color(0xFF5B5C69));
  static Color get accent =>
      _pick(const Color(0xFFBFC2FF), const Color(0xFF4F55C7));
  static Color get onAccent =>
      _pick(const Color(0xFF272A78), const Color(0xFFFFFFFF));
  static Color get onAccentStrong =>
      _pick(const Color(0xFF4A4E83), const Color(0xFFE1E0FF));
  static Color get secContainer =>
      _pick(const Color(0xFF3F4165), const Color(0xFFE1E0FF));
  static Color get onSecContainer =>
      _pick(const Color(0xFFDFE0FF), const Color(0xFF1A1C5C));
  static Color get danger =>
      _pick(const Color(0xFFFFB4AB), const Color(0xFFBA1A1A));

  static Color get blobViolet =>
      _pick(const Color(0x577A80FF), const Color(0x667A80FF));
  static Color get blobPink =>
      _pick(const Color(0x33FF80BE), const Color(0x4DFF80BE));
  static Color get blobTeal =>
      _pick(const Color(0x333CC8D2), const Color(0x4D3CC8D2));

  static Color get glassTint =>
      _pick(const Color(0x12FFFFFF), const Color(0x0F000000));
  static Color get glassBorder =>
      _pick(const Color(0x24FFFFFF), const Color(0x1F000000));
  static Color get glassBarTint =>
      _pick(const Color(0x9E22232C), const Color(0xD9FFFFFF));

  static Color get dotIdle =>
      _pick(const Color(0xFF2C2C32), const Color(0xFFD9D9E3));
  static Color get progressTrack =>
      _pick(const Color(0xFF27272D), const Color(0xFFE2E2EC));
}
