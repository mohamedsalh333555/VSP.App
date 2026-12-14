import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/features/player/services/stadium_filter_sort_service.dart';
import 'package:vsp_application/features/player/widgets/all_stadiums/all_stadiums_filter_sheet.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

void main() {
  for (final locale in const [Locale('ar'), Locale('en')]) {
    testWidgets('stadium filter fits at 320px and applies in ${locale.languageCode}', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 500);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final ar = locale.languageCode == 'ar';
      StadiumSortOption? sort;
      await tester.pumpWidget(MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.4)),
          child: child!,
        ),
        home: Scaffold(body: Builder(builder: (context) => TextButton(
          onPressed: () => AllStadiumsFilterSheet.show(
            context: context, initialSortOption: StadiumSortOption.featured,
            initialFloorType: 'All', isArabic: ar,
            onApply: (value, _) => sort = value, onReset: () {},
          ),
          child: const Text('Open filter'),
        ))),
      ));
      await tester.tap(find.text('Open filter'));
      await tester.pumpAndSettle();
      final price = find.text(ar ? 'الأقل سعراً' : 'Lowest Price');
      await tester.ensureVisible(price);
      await tester.tap(price);
      await tester.pumpAndSettle();
      final apply = find.text(ar ? 'تطبيق الفلترة' : 'Apply Filters');
      await tester.ensureVisible(apply);
      await tester.tap(apply);
      await tester.pumpAndSettle();
      expect(sort, StadiumSortOption.priceLowToHigh);
      expect(tester.takeException(), isNull);
    });
  }
}
