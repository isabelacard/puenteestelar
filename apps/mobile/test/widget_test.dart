import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:puenteestelar_app/app.dart';

void main() {
  testWidgets('PuenteEstelarApp renders smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: PuenteEstelarApp()));
    expect(find.text('Puente Estelar'), findsOneWidget);
  });
}
