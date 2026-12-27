import 'package:data_vault/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Home UI has uniform card sizes and no Restore backup',
      (tester) async {
    await tester.pumpWidget(const DataVaultApp());

    expect(find.text('Search'), findsOneWidget);
    expect(find.text('START ADDING'), findsOneWidget);
    expect(find.text('Everything stays on your device.'), findsOneWidget);
    expect(find.text('Restore backup'), findsNothing);

    final peopleBox = tester.getSize(
      find.ancestor(
        of: find.text('People'),
        matching: find.byType(Container),
      ).first,
    );
    final notesBox = tester.getSize(
      find.ancestor(
        of: find.text('Notes'),
        matching: find.byType(Container),
      ).first,
    );
    final buyBox = tester.getSize(
      find.ancestor(
        of: find.text('Want to Buy'),
        matching: find.byType(Container),
      ).first,
    );
    final websiteBox = tester.getSize(
      find.ancestor(
        of: find.text('Website'),
        matching: find.byType(Container),
      ).first,
    );

    expect(peopleBox, equals(notesBox));
    expect(buyBox, equals(notesBox));
    expect(websiteBox, equals(notesBox));
  });

  testWidgets('Tapping profile circle opens ProfileScreen and edits name',
      (tester) async {
    await tester.pumpWidget(const DataVaultApp());

    await tester.tap(find.byKey(const Key('profile_avatar_button')));
    await tester.pumpAndSettle();

    expect(find.text('Premium · Personal'), findsOneWidget);
    expect(find.text('Save backup'), findsOneWidget);
    expect(find.text('Rate app'), findsOneWidget);
    expect(find.text('Send feedback'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
    expect(find.text('About'), findsOneWidget);

    await tester.tap(find.byKey(const Key('edit_profile_button')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Akash');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Akash'), findsOneWidget);
  });
}
