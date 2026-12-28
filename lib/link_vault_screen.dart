import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class ParsedLinkInfo {
  const ParsedLinkInfo({
    required this.normalizedUrl,
    required this.host,
    required this.suggestedName,
  });

  final String normalizedUrl;
  final String host;
  final String suggestedName;
}

/// Extracts a clean host and human-readable title from any URL.
ParsedLinkInfo? parseLinkInfo(String rawInput, {String fallbackSuffix = 'Item'}) {
  final trimmed = rawInput.trim();
  if (trimmed.isEmpty) return null;

  final withScheme = trimmed.contains('://') ? trimmed : 'https://$trimmed';
  final uri = Uri.tryParse(withScheme);
  if (uri == null || uri.host.isEmpty || !uri.host.contains('.')) {
    return null;
  }

  final host = uri.host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');
  final segments = uri.pathSegments.where((s) => s.trim().isNotEmpty).toList();

  String? candidateSlug;
  for (final seg in segments) {
    final lower = seg.toLowerCase();
    if (lower == 'dp' || lower == 'gp' || lower == 'p' || lower == 'buy') {
      break;
    }
    if (RegExp(r'^[a-z0-9]{8,}$').hasMatch(lower) && !lower.contains('-')) {
      continue;
    }
    if (seg.contains('-') || seg.contains('_') || seg.length >= 4) {
      if (candidateSlug == null || seg.length > candidateSlug.length) {
        candidateSlug = seg;
      }
    }
  }

  String suggestedName = '';
  if (candidateSlug != null) {
    final cleaned = Uri.decodeComponent(candidateSlug)
        .replaceAll(RegExp(r'\.[a-zA-Z0-9]{2,4}$'), '')
        .replaceAll(RegExp(r'[-_]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (cleaned.isNotEmpty) {
      suggestedName = cleaned
          .split(' ')
          .where((w) => w.isNotEmpty)
          .map((w) {
            if (w.length <= 4 && w == w.toUpperCase()) return w;
            return w[0].toUpperCase() + w.substring(1);
          })
          .join(' ');
    }
  }

  if (suggestedName.isEmpty) {
    final base = host.split('.').first;
    final titled = '${base[0].toUpperCase()}${base.substring(1)}';
    suggestedName = fallbackSuffix.isEmpty ? titled : '$titled $fallbackSuffix';
  }

  return ParsedLinkInfo(
    normalizedUrl: uri.toString(),
    host: host,
    suggestedName: suggestedName,
  );
}

/// Extracts the first URL found inside a shared text string (common in browser shares).
String? extractFirstUrl(String text) {
  final match = RegExp(r'https?://\S+').firstMatch(text);
  return match?.group(0);
}

class SavedLinkItem {
  const SavedLinkItem({
    required this.id,
    required this.name,
    required this.category,
    required this.createdAt,
    this.url,
    this.host,
  });

  final String id;
  final String name;
  final String category;
  final DateTime createdAt;
  final String? url;
  final String? host;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'createdAt': createdAt.toIso8601String(),
        'url': url,
        'storeHost': host,
      };

  factory SavedLinkItem.fromJson(Map<String, dynamic> json) {
    return SavedLinkItem(
      id: json['id'] as String,
      name: json['name'] as String,
      category: (json['category'] as String?) ?? '',
      createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime.now(),
      url: json['url'] as String?,
      host: json['storeHost'] as String?,
    );
  }
}

class LinkVaultConfig {
  const LinkVaultConfig({
    required this.title,
    required this.storageKey,
    required this.emptyIcon,
    required this.emptySubtitle,
    required this.badgeFallbackIcon,
    required this.openActionIcon,
    required this.openActionTooltip,
    required this.sheetTitleAdd,
    required this.linkHint,
    required this.nameHint,
    required this.categoryHint,
    required this.fallbackNameSuffix,
  });

  final String title;
  final String storageKey;
  final IconData emptyIcon;
  final String emptySubtitle;
  final IconData badgeFallbackIcon;
  final IconData openActionIcon;
  final String openActionTooltip;
  final String sheetTitleAdd;
  final String linkHint;
  final String nameHint;
  final String categoryHint;
  final String fallbackNameSuffix;
}

class LinkVaultScreen extends StatefulWidget {
  const LinkVaultScreen({
    super.key,
    required this.config,
    this.initialSharedUrl,
    this.initialSharedTitle,
  });

  final LinkVaultConfig config;
  final String? initialSharedUrl;
  final String? initialSharedTitle;

  @override
  State<LinkVaultScreen> createState() => _LinkVaultScreenState();
}

class _LinkVaultScreenState extends State<LinkVaultScreen> {
  int _selectedTab = 0; // 0 = All, 1 = Categories
  String? _selectedCategoryFilter;
  List<SavedLinkItem> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadItems();
    if (widget.initialSharedUrl != null &&
        widget.initialSharedUrl!.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _openAddOrEditSheet(
            prefillUrl: widget.initialSharedUrl,
            prefillTitle: widget.initialSharedTitle,
          );
        }
      });
    }
  }

  Future<void> _loadItems() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(widget.config.storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _items = decoded
            .map((e) => SavedLinkItem.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _items = [];
      }
    }
    if (mounted) {
      setState(() {
        _loading = false;
      });
    }
  }

  Future<void> _saveItems() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      widget.config.storageKey,
      jsonEncode(_items.map((e) => e.toJson()).toList()),
    );
  }

  List<String> get _customCategories {
    final set = <String>{};
    for (final item in _items) {
      if (item.category.trim().isNotEmpty) {
        set.add(item.category.trim());
      }
    }
    return set.toList()..sort();
  }

  Future<void> _openAddOrEditSheet({
    SavedLinkItem? existing,
    String? prefillUrl,
    String? prefillTitle,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF111111),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: Color(0xFF242424), width: 1),
      ),
      builder: (_) => _AddLinkItemSheet(
        config: widget.config,
        existing: existing,
        prefillUrl: prefillUrl,
        prefillTitle: prefillTitle,
        existingCategories: _customCategories,
        onSave: (item) {
          setState(() {
            if (existing != null) {
              final idx = _items.indexWhere((e) => e.id == existing.id);
              if (idx != -1) {
                _items[idx] = item;
              }
            } else {
              _items.insert(0, item);
            }
          });
          _saveItems();
        },
      ),
    );
  }

  Future<void> _copyLink(SavedLinkItem item) async {
    if (item.url == null) return;
    await Clipboard.setData(ClipboardData(text: item.url!));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Link copied'),
        duration: Duration(seconds: 2),
        backgroundColor: Color(0xFF1C1C1E),
      ),
    );
  }

  Future<void> _openLink(SavedLinkItem item) async {
    if (item.url == null) return;
    final uri = Uri.tryParse(item.url!);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _deleteItem(SavedLinkItem item) {
    setState(() {
      _items.removeWhere((e) => e.id == item.id);
    });
    _saveItems();
  }

  @override
  Widget build(BuildContext context) {
    final displayedItems = _selectedTab == 1 && _selectedCategoryFilter != null
        ? _items
            .where((e) => e.category == _selectedCategoryFilter)
            .toList()
        : _items;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            if (_selectedTab == 1 && _selectedCategoryFilter != null) {
              setState(() {
                _selectedCategoryFilter = null;
              });
            } else {
              Navigator.of(context).pop();
            }
          },
        ),
        title: Text(
          _selectedTab == 1 && _selectedCategoryFilter != null
              ? _selectedCategoryFilter!
              : widget.config.title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        key: const Key('add_vault_item_fab'),
        onPressed: () => _openAddOrEditSheet(),
        elevation: 0,
        highlightElevation: 0,
        backgroundColor: const Color(0xFFF2F2F2),
        foregroundColor: Colors.black,
        shape: const CircleBorder(),
        child: const Icon(Icons.add, size: 28),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: Color(0xFF1E1E1E), width: 1),
          ),
        ),
        child: NavigationBar(
          backgroundColor: const Color(0xFF0A0A0A),
          indicatorColor: const Color(0xFF242424),
          selectedIndex: _selectedTab,
          onDestinationSelected: (index) {
            setState(() {
              _selectedTab = index;
              if (index == 0) {
                _selectedCategoryFilter = null;
              }
            });
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.list_alt_outlined, color: Color(0xFF8E8E93)),
              selectedIcon: Icon(Icons.list_alt, color: Colors.white),
              label: 'All',
            ),
            NavigationDestination(
              icon: Icon(Icons.category_outlined, color: Color(0xFF8E8E93)),
              selectedIcon: Icon(Icons.category, color: Colors.white),
              label: 'Categories',
            ),
          ],
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: Colors.white),
            )
          : _selectedTab == 1 && _selectedCategoryFilter == null
              ? _buildCategoriesView()
              : _buildItemsView(displayedItems),
    );
  }

  Widget _buildItemsView(List<SavedLinkItem> items) {
    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                widget.config.emptyIcon,
                color: const Color(0xFF48484A),
                size: 48,
              ),
              const SizedBox(height: 16),
              const Text(
                'Nothing saved yet',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.config.emptySubtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF8E8E93),
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = items[index];
        return _LinkItemCard(
          item: item,
          config: widget.config,
          onCopy: () => _copyLink(item),
          onOpen: () => _openLink(item),
          onEdit: () => _openAddOrEditSheet(existing: item),
          onDelete: () => _deleteItem(item),
        );
      },
    );
  }

  Widget _buildCategoriesView() {
    final categories = _customCategories;
    if (categories.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(
                Icons.category_outlined,
                color: Color(0xFF48484A),
                size: 48,
              ),
              SizedBox(height: 16),
              Text(
                'No categories yet',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Create a category when adding an item.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF8E8E93),
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      itemCount: categories.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final category = categories[index];
        final count = _items.where((e) => e.category == category).length;
        return InkWell(
          onTap: () {
            setState(() {
              _selectedCategoryFilter = category;
            });
          },
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
            decoration: BoxDecoration(
              color: const Color(0xFF0E0E0E),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFF242424), width: 1),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.folder_outlined,
                  color: Colors.white,
                  size: 22,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    category,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  '$count',
                  style: const TextStyle(
                    color: Color(0xFF8E8E93),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.chevron_right,
                  color: Color(0xFF8E8E93),
                  size: 20,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _LinkItemCard extends StatelessWidget {
  const _LinkItemCard({
    required this.item,
    required this.config,
    required this.onCopy,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
  });

  final SavedLinkItem item;
  final LinkVaultConfig config;
  final VoidCallback onCopy;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final hasLink = item.url != null && item.url!.isNotEmpty;

    return InkWell(
      onTap: onEdit,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF0E0E0E),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFF242424), width: 1),
        ),
        child: Row(
          children: [
            _LinkPreviewBadge(
              host: item.host,
              fallbackIcon: config.badgeFallbackIcon,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                    ),
                  ),
                  if (item.category.isNotEmpty || item.host != null) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (item.category.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1A1A1A),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: const Color(0xFF2C2C2E),
                                width: 1,
                              ),
                            ),
                            child: Text(
                              item.category,
                              style: const TextStyle(
                                color: Color(0xFFD1D1D6),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        if (item.host != null)
                          Text(
                            item.host!,
                            style: const TextStyle(
                              color: Color(0xFF8E8E93),
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (hasLink) ...[
              IconButton(
                tooltip: 'Copy link',
                onPressed: onCopy,
                icon: const Icon(
                  Icons.copy_outlined,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              IconButton(
                tooltip: config.openActionTooltip,
                onPressed: onOpen,
                icon: Icon(
                  config.openActionIcon,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ],
            PopupMenuButton<String>(
              icon: const Icon(
                Icons.more_vert,
                color: Color(0xFF8E8E93),
                size: 20,
              ),
              color: const Color(0xFF1A1A1A),
              onSelected: (value) {
                if (value == 'edit') onEdit();
                if (value == 'delete') onDelete();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'edit',
                  child: Text('Edit', style: TextStyle(color: Colors.white)),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Text(
                    'Delete',
                    style: TextStyle(color: Color(0xFFFF453A)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LinkPreviewBadge extends StatelessWidget {
  const _LinkPreviewBadge({
    required this.fallbackIcon,
    this.host,
  });

  final String? host;
  final IconData fallbackIcon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF2C2C2E), width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: host != null
          ? Image.network(
              'https://www.google.com/s2/favicons?domain=$host&sz=64',
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => Icon(
                fallbackIcon,
                color: Colors.white,
                size: 20,
              ),
            )
          : Icon(
              fallbackIcon,
              color: Colors.white,
              size: 20,
            ),
    );
  }
}

class _AddLinkItemSheet extends StatefulWidget {
  const _AddLinkItemSheet({
    required this.config,
    required this.existingCategories,
    required this.onSave,
    this.existing,
    this.prefillUrl,
    this.prefillTitle,
  });

  final LinkVaultConfig config;
  final SavedLinkItem? existing;
  final String? prefillUrl;
  final String? prefillTitle;
  final List<String> existingCategories;
  final void Function(SavedLinkItem item) onSave;

  @override
  State<_AddLinkItemSheet> createState() => _AddLinkItemSheetState();
}

class _AddLinkItemSheetState extends State<_AddLinkItemSheet> {
  late final TextEditingController _linkController;
  late final TextEditingController _nameController;
  late final TextEditingController _categoryController;

  ParsedLinkInfo? _parsedPreview;
  bool _nameEditedManually = false;

  @override
  void initState() {
    super.initState();
    final initialUrl = widget.existing?.url ?? widget.prefillUrl ?? '';
    _linkController = TextEditingController(text: initialUrl);
    _nameController = TextEditingController(
      text: widget.existing?.name ?? widget.prefillTitle ?? '',
    );
    _categoryController =
        TextEditingController(text: widget.existing?.category ?? '');
    _nameEditedManually = widget.existing != null ||
        (widget.prefillTitle != null && widget.prefillTitle!.trim().isNotEmpty);

    if (initialUrl.isNotEmpty) {
      _parsedPreview = parseLinkInfo(
        initialUrl,
        fallbackSuffix: widget.config.fallbackNameSuffix,
      );
      if (_parsedPreview != null && _nameController.text.trim().isEmpty) {
        _nameController.text = _parsedPreview!.suggestedName;
      }
    }
  }

  @override
  void dispose() {
    _linkController.dispose();
    _nameController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  void _onLinkChanged(String value) {
    final parsed = parseLinkInfo(
      value,
      fallbackSuffix: widget.config.fallbackNameSuffix,
    );
    setState(() {
      _parsedPreview = parsed;
      if (parsed != null && !_nameEditedManually) {
        _nameController.text = parsed.suggestedName;
      }
    });
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isNotEmpty) {
      _linkController.text = text;
      _onLinkChanged(text);
    }
  }

  InputDecoration _fieldDecoration({
    required String hint,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF6E6E73)),
      filled: true,
      fillColor: const Color(0xFF1A1A1A),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF2C2C2E)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF2C2C2E)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.white),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFF3A3A3C),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              widget.existing == null
                  ? widget.config.sheetTitleAdd
                  : 'Edit Item',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('vault_link_field'),
              controller: _linkController,
              onChanged: _onLinkChanged,
              style: const TextStyle(color: Colors.white, fontSize: 14.5),
              cursorColor: Colors.white,
              decoration: _fieldDecoration(
                hint: widget.config.linkHint,
                suffixIcon: IconButton(
                  tooltip: 'Paste',
                  onPressed: _pasteFromClipboard,
                  icon: const Icon(
                    Icons.content_paste,
                    color: Color(0xFF8E8E93),
                    size: 20,
                  ),
                ),
              ),
            ),
            if (_parsedPreview != null) ...[
              const SizedBox(height: 12),
              Container(
                key: const Key('link_preview_card'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF181818),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF2C2C2E), width: 1),
                ),
                child: Row(
                  children: [
                    _LinkPreviewBadge(
                      host: _parsedPreview!.host,
                      fallbackIcon: widget.config.badgeFallbackIcon,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _nameController.text.trim().isNotEmpty
                                ? _nameController.text.trim()
                                : _parsedPreview!.suggestedName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _parsedPreview!.host,
                            style: const TextStyle(
                              color: Color(0xFF8E8E93),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.check_circle_outline,
                      color: Colors.white,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              key: const Key('vault_name_field'),
              controller: _nameController,
              onChanged: (v) {
                _nameEditedManually = v.trim().isNotEmpty;
                setState(() {});
              },
              style: const TextStyle(color: Colors.white, fontSize: 15),
              cursorColor: Colors.white,
              decoration: _fieldDecoration(hint: widget.config.nameHint),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('vault_category_field'),
              controller: _categoryController,
              style: const TextStyle(color: Colors.white, fontSize: 15),
              cursorColor: Colors.white,
              decoration: _fieldDecoration(hint: widget.config.categoryHint),
            ),
            if (widget.existingCategories.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: widget.existingCategories.map((cat) {
                  final selected = _categoryController.text.trim() == cat;
                  return ChoiceChip(
                    label: Text(cat),
                    selected: selected,
                    onSelected: (_) {
                      setState(() {
                        _categoryController.text = cat;
                      });
                    },
                    backgroundColor: const Color(0xFF1A1A1A),
                    selectedColor: Colors.white,
                    labelStyle: TextStyle(
                      color: selected ? Colors.black : Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                    side: const BorderSide(color: Color(0xFF2C2C2E)),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                key: const Key('save_vault_item_button'),
                onPressed: () {
                  final name = _nameController.text.trim().isNotEmpty
                      ? _nameController.text.trim()
                      : (_parsedPreview?.suggestedName ?? '');
                  if (name.isEmpty) return;

                  final item = SavedLinkItem(
                    id: widget.existing?.id ??
                        DateTime.now().microsecondsSinceEpoch.toString(),
                    name: name,
                    category: _categoryController.text.trim(),
                    createdAt: widget.existing?.createdAt ?? DateTime.now(),
                    url: _parsedPreview?.normalizedUrl,
                    host: _parsedPreview?.host,
                  );
                  widget.onSave(item);
                  Navigator.of(context).pop();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: const Text(
                  'Save',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
