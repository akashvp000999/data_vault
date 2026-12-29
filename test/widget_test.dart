import 'package:data_vault/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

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

    await tester.tap(find.byKey(const Key('edit_profile_button')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Akash');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Akash'), findsOneWidget);
  });

  testWidgets(
      'Want to Buy extracts name from link, hides raw URL, shows copy & buy icons, and groups by custom category',
      (tester) async {
    await tester.pumpWidget(const DataVaultApp());

    await tester.tap(find.text('Want to Buy'));
    await tester.pumpAndSettle();

    expect(find.text('All'), findsOneWidget);
    expect(find.text('Categories'), findsOneWidget);

    await tester.tap(find.byKey(const Key('add_vault_item_fab')));
    await tester.pumpAndSettle();

    const sampleUrl =
        'https://www.amazon.in/Sony-WH-1000XM5-Wireless-Headphones/dp/B09XS7JWHH';
    await tester.enterText(
      find.byKey(const Key('vault_link_field')),
      sampleUrl,
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('link_preview_card')), findsOneWidget);
    expect(
      find.text('Sony WH 1000XM5 Wireless Headphones'),
      findsAtLeastNWidgets(1),
    );

    await tester.enterText(
      find.byKey(const Key('vault_category_field')),
      'Tech',
    );
    await tester.tap(find.byKey(const Key('save_vault_item_button')));
    await tester.pumpAndSettle();

    expect(find.text(sampleUrl), findsNothing);
    expect(find.text('Sony WH 1000XM5 Wireless Headphones'), findsOneWidget);
    expect(find.text('Tech'), findsOneWidget);
    expect(find.byTooltip('Copy link'), findsOneWidget);
    expect(find.byTooltip('Buy'), findsOneWidget);

    await tester.tap(find.text('Categories'));
    await tester.pumpAndSettle();

    expect(find.text('Tech'), findsOneWidget);
  });

  testWidgets('Website tab uses Website perspective with Open website icon',
      (tester) async {
    await tester.pumpWidget(const DataVaultApp());

    await tester.tap(find.text('Website'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('add_vault_item_fab')));
    await tester.pumpAndSettle();

    const sampleUrl = 'https://flutter.dev/multi-platform/web';
    await tester.enterText(
      find.byKey(const Key('vault_link_field')),
      sampleUrl,
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('vault_category_field')),
      'Dev',
    );
    await tester.tap(find.byKey(const Key('save_vault_item_button')));
    await tester.pumpAndSettle();

    expect(find.text(sampleUrl), findsNothing);
    expect(find.text('Dev'), findsOneWidget);
    expect(find.byTooltip('Copy link'), findsOneWidget);
    expect(find.byTooltip('Open website'), findsOneWidget);
  });

  testWidgets(
      'Shared link opens Where to add picker with all tabs and routes to Website',
      (tester) async {
    await tester.pumpWidget(
      const DataVaultApp(
        initialSharedUrl: 'https://dart.dev/guides/language',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Where to add?'), findsOneWidget);
    expect(find.byKey(const Key('share_dest_People')), findsOneWidget);
    expect(find.byKey(const Key('share_dest_Notes')), findsOneWidget);
    expect(find.byKey(const Key('share_dest_Want to Buy')), findsOneWidget);
    expect(find.byKey(const Key('share_dest_Website')), findsOneWidget);

    await tester.tap(find.byKey(const Key('share_dest_Website')));
    await tester.pumpAndSettle();

    expect(find.text('Add Website'), findsOneWidget);
    expect(find.byKey(const Key('link_preview_card')), findsOneWidget);
  });

  testWidgets('Profile About screen shows version info and Instagram creator',
      (tester) async {
    await tester.pumpWidget(const DataVaultApp());

    await tester.tap(find.byKey(const Key('profile_avatar_button')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();

    expect(find.text('Data Vault'), findsOneWidget);
    expect(find.text('1.0.0'), findsOneWidget);
    expect(find.text('Creator'), findsOneWidget);
    expect(find.text('@akashvp09'), findsOneWidget);
    expect(find.byKey(const Key('creator_instagram_link')), findsOneWidget);
    expect(find.text('GitHub'), findsOneWidget);
    expect(find.text('akashvp000999'), findsOneWidget);
    expect(find.byKey(const Key('creator_github_link')), findsOneWidget);
  });

  testWidgets(
      'People tab works properly with requested removals, Recent Uploaded, Search fields, and Add Person',
      (tester) async {
    await tester.pumpWidget(const DataVaultApp());

    await tester.tap(find.text('People'));
    await tester.pumpAndSettle();

    // Dashboard checks
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Recent Uploaded'), findsOneWidget);
    expect(find.text('Recent People'), findsNothing);
    expect(find.text('Voice Note'), findsNothing);

    // Center + Create sheet checks (no Voice Note or Relationship)
    await tester.tap(find.byKey(const Key('people_center_add_btn')));
    await tester.pumpAndSettle();

    expect(find.text('Add Person'), findsWidgets);
    expect(find.text('Add Information'), findsOneWidget);
    expect(find.text('Add File'), findsWidgets);
    expect(find.text('Custom Field'), findsOneWidget);
    expect(find.text('Voice Note'), findsNothing);
    expect(find.text('Relationship'), findsNothing);

    // Add a person
    await tester.tap(find.text('New contact profile'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('person_name_field')),
      'Aarav Mehta',
    );
    await tester.enterText(
      find.byKey(const Key('person_role_field')),
      'Engineer',
    );
    await tester.enterText(
      find.byKey(const Key('person_location_field')),
      'Mumbai',
    );
    await tester.tap(find.byKey(const Key('save_person_button')));
    await tester.pumpAndSettle();

    expect(find.text('Aarav Mehta'), findsOneWidget);

    // Hamburger drawer checks (no Relationships, Manage Fields, Categories & Sections, App Settings)
    await tester.tap(find.byKey(const Key('people_drawer_button')));
    await tester.pumpAndSettle();

    expect(find.text('Documents & Media'), findsOneWidget);
    expect(find.text('Recycle Bin'), findsOneWidget);
    expect(find.text('Import / Export'), findsOneWidget);
    expect(find.text('Relationships'), findsNothing);
    expect(find.text('Manage Fields'), findsNothing);
    expect(find.text('Categories & Sections'), findsNothing);
    expect(find.text('App Settings'), findsNothing);

    // Close drawer and check Search tab retains Fields & Filters
    await tester.tap(find.text('Search').last);
    await tester.pumpAndSettle();

    expect(find.text('Filters'), findsOneWidget);
    expect(find.text('Fields'), findsOneWidget);
  });
}
