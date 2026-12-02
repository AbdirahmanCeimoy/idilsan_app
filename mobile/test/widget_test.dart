import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:idilsan_mobile/main.dart';

void main() {
  testWidgets('IDILSAN app boots', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: IdilsanApp()));
    await tester.pump();
    expect(find.text('Marketplace Home'), findsOneWidget);
  });
}
