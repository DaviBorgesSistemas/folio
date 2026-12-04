import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio/features/onboarding/data/repositories/onboarding_repository_impl.dart';
import 'package:folio/features/settings/data/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('AppSettings', () {
    test(
      'padrões: tema do sistema, sem autoplay, sem WhatsApp, com lixeira',
      () async {
        SharedPreferences.setMockInitialValues({});
        final s = await AppSettings.load();
        expect(s.themeMode.value, ThemeMode.system);
        expect(s.autoplayVideos.value, isFalse);
        expect(s.showWhatsApp.value, isFalse);
        expect(s.moveToTrash.value, isTrue);
      },
    );

    test('grava cada valor e notifica quem escuta', () async {
      SharedPreferences.setMockInitialValues({});
      final s = await AppSettings.load();
      var calls = 0;
      s.themeMode.addListener(() => calls++);

      s
        ..setThemeMode(ThemeMode.dark)
        ..setAutoplayVideos(true)
        ..setShowWhatsApp(true)
        ..setMoveToTrash(false);
      expect(calls, 1);

      final again = await AppSettings.load();
      expect(again.themeMode.value, ThemeMode.dark);
      expect(again.autoplayVideos.value, isTrue);
      expect(again.showWhatsApp.value, isTrue);
      expect(again.moveToTrash.value, isFalse);
    });

    test('tema salvo inválido volta para o do sistema', () async {
      SharedPreferences.setMockInitialValues({'settings_theme_mode': 'roxo'});
      final s = await AppSettings.load();
      expect(s.themeMode.value, ThemeMode.system);
    });
  });

  group('OnboardingRepositoryImpl', () {
    test('começa pendente e fica concluído depois de complete()', () async {
      SharedPreferences.setMockInitialValues({});
      final repo = OnboardingRepositoryImpl();
      expect(await repo.isCompleted(), isFalse);
      await repo.complete();
      expect(await repo.isCompleted(), isTrue);
      expect(await OnboardingRepositoryImpl().isCompleted(), isTrue);
    });
  });
}
