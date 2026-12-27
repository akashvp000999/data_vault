import 'package:data_vault/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('StartAddingScreen renders exact UI elements', (tester) async {
    await tester.pumpWidget(const DataVaultApp());

    expect(find.text('Search'), findsOneWidget);
    expect(find.text('START ADDING'), findsOneWidget);
    expect(find.text('Everything stays on your device.'), findsOneWidget);

    expect(find.text('People'), findsOneWidget);
    expect(find.text('Keep track of people'), findsOneWidget);

    expect(find.text('Notes'), findsOneWidget);
    expect(find.text('Write and organize'), findsOneWidget);

    expect(find.text('Want to Buy'), findsOneWidget);
    expect(find.text('Save things you want'), findsOneWidget);

    expect(find.text('Website'), findsOneWidget);
    expect(find.text('Save useful links'), findsOneWidget);

    expect(find.text('Restore backup'), findsOneWidget);
    expect(find.byIcon(Icons.add), findsOneWidget);
  });
}
