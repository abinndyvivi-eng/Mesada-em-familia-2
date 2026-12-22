import 'package:flutter_test/flutter_test.dart';
import 'package:mesada_em_familia/main.dart';

void main() {
  testWidgets('aplicativo inicia', (tester) async {
    await tester.pumpWidget(const MesadaApp());
    expect(find.byType(MesadaApp), findsOneWidget);
  });
}
