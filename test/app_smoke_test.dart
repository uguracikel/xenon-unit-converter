import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xenon_unit_converter/app/app_controller.dart';
import 'package:xenon_unit_converter/main.dart';

AppController _controller() {
  final c = AppController();
  c.settings = const AppSettings(autoUpdate: false, autoRates: false);
  return c;
}

void main() {
  testWidgets('Ana ekran açılır, kategori seçilip dönüşüm yapılır (telefon)', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(XenonApp(controller: _controller()));
    await tester.pumpAndSettle();
    expect(find.text('XENON UNIT CONVERTER'), findsOneWidget);
    expect(find.text('Tüm Birimler Tek Uygulamada.'), findsOneWidget);

    // Akıllı arama
    await tester.enterText(find.byType(TextField).first, '100 km to mi');
    await tester.pumpAndSettle();
    expect(find.textContaining('62,137119'), findsOneWidget);

    await tester.tap(find.textContaining('62,137119'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Uzunluk'), findsWidgets);
    expect(find.textContaining('Aynı anda tüm birimler'), findsOneWidget);

    // Geçmiş zamanlayıcısının çalışması için bekle
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('Geniş ekran (Windows) iki panelli düzen', (tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(XenonApp(controller: _controller()));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.textContaining('Aynı anda tüm birimler'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('Araçlar ve ayarlar sekmeleri açılır', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(XenonApp(controller: _controller()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Araçlar'));
    await tester.pumpAndSettle();
    expect(find.text('Hesap makinesi'), findsWidgets);
    await tester.tap(find.text('Ayarlar'));
    await tester.pumpAndSettle();
    expect(find.text('Sayı biçimi'), findsOneWidget);
  });
}
