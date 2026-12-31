import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafca/core/app/rafca_app.dart';
import 'package:rafca/core/database/app_database.dart';
import 'package:rafca/core/localization/locale_controller.dart';

class _TrLocaleController extends LocaleController {
  _TrLocaleController() {
    state = const Locale('tr');
  }
}

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('app boots and renders the home screen', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          localeControllerProvider.overrideWith((ref) => _TrLocaleController()),
        ],
        child: const RafcaApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kitaplık'), findsOneWidget);
    expect(find.bySemanticsLabel('Raf Tara'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
}
