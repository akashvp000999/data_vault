import 'package:material_ui/material_ui.dart';

import 'link_vault_screen.dart';

class WantToBuyScreen extends StatelessWidget {
  const WantToBuyScreen({
    super.key,
    this.initialSharedUrl,
    this.initialSharedTitle,
  });

  final String? initialSharedUrl;
  final String? initialSharedTitle;

  static const LinkVaultConfig _config = LinkVaultConfig(
    title: 'Want to Buy',
    storageKey: 'want_to_buy_items_v1',
    emptyIcon: Icons.shopping_cart_outlined,
    emptySubtitle: 'Tap + to add a product link or name.',
    badgeFallbackIcon: Icons.shopping_bag_outlined,
    openActionIcon: Icons.shopping_bag_outlined,
    openActionTooltip: 'Buy',
    sheetTitleAdd: 'Add to Want to Buy',
    linkHint: 'Paste product link (optional)',
    nameHint: 'Product name',
    categoryHint: 'Category (e.g. Tech, Shoes)',
    fallbackNameSuffix: 'Item',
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
