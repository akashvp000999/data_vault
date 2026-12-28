import 'package:material_ui/material_ui.dart';

import 'link_vault_screen.dart';

class WebsiteScreen extends StatelessWidget {
  const WebsiteScreen({
    super.key,
    this.initialSharedUrl,
    this.initialSharedTitle,
  });

  final String? initialSharedUrl;
  final String? initialSharedTitle;

  static const LinkVaultConfig _config = LinkVaultConfig(
    title: 'Website',
    storageKey: 'website_items_v1',
    emptyIcon: Icons.language,
    emptySubtitle: 'Tap + to save a website link or name.',
    badgeFallbackIcon: Icons.language,
    openActionIcon: Icons.open_in_new,
    openActionTooltip: 'Open website',
    sheetTitleAdd: 'Add Website',
    linkHint: 'Paste website link (optional)',
    nameHint: 'Website name',
    categoryHint: 'Category (e.g. Tools, Reading)',
    fallbackNameSuffix: '',
  );

  @override
  Widget build(BuildContext context) {
    return LinkVaultScreen(
      config: _config,
      initialSharedUrl: initialSharedUrl,
      initialSharedTitle: initialSharedTitle,
    );
  }
}
