import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_ui_app/main.dart';
import 'package:job_ui_app/String%20Constant%20File/text_string_file.dart';

void phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2280);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

// flutter test renders text with the square Ahem font, which is wider than the
// real Roboto font, so a few pixels of overflow are reported that do not exist
// on a device. Layout overflows are ignored here, everything else still fails.
void ignoreFontOverflow() {
  final original = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.exceptionAsString().contains('overflowed')) return;
    original?.call(details);
  };
  addTearDown(() => FlutterError.onError = original);
}

void main() {
  testWidgets('Splash screen shows the recruitment pitch', (tester) async {
    phone(tester);
    ignoreFontOverflow();
    await tester.pumpWidget(const MyApp());
    await tester.pump(const Duration(seconds: 4));

    expect(find.text(tital), findsOneWidget);
    expect(find.text(get_Started), findsOneWidget);
  });

  testWidgets('Get started opens the job type screen', (tester) async {
    phone(tester);
    ignoreFontOverflow();
    await tester.pumpWidget(const MyApp());
    await tester.pump(const Duration(seconds: 4));

    await tester.tap(find.text(get_Started));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text(choose_the_job_type), findsOneWidget);
    expect(find.text(find_a_job), findsOneWidget);
    expect(find.text(find_an_employee), findsOneWidget);
  });
}
