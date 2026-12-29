import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'link_vault_screen.dart';
import 'people_app.dart';
import 'want_to_buy_screen.dart';
import 'website_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.black,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const DataVaultApp());
}

class DataVaultApp extends StatelessWidget {
  const DataVaultApp({
    super.key,
    this.initialSharedUrl,
    this.initialSharedTitle,
  });

  final String? initialSharedUrl;
  final String? initialSharedTitle;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Data Vault',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.black,
        colorScheme: const ColorScheme.dark(
          surface: Colors.black,
          primary: Colors.white,
          onPrimary: Colors.black,
          secondary: Color(0xFFF2F2F2),
          onSecondary: Colors.black,
          onSurface: Colors.white,
          onSurfaceVariant: Color(0xFF8E8E93),
          outline: Color(0xFF242424),
        ),
      ),
      home: StartAddingScreen(
        initialSharedUrl: initialSharedUrl,
        initialSharedTitle: initialSharedTitle,
      ),
    );
  }
}

class _CategoryItem {
  const _CategoryItem({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;
}

class StartAddingScreen extends StatefulWidget {
  const StartAddingScreen({
    super.key,
    this.initialSharedUrl,
    this.initialSharedTitle,
  });

  final String? initialSharedUrl;
  final String? initialSharedTitle;

  @override
  State<StartAddingScreen> createState() => _StartAddingScreenState();
}

class _StartAddingScreenState extends State<StartAddingScreen> {
  static const MethodChannel _shareChannel = MethodChannel('data_vault/share');

  String _profileName = '';
  Uint8List? _profileImageBytes;

  static const List<_CategoryItem> _categories = [
    _CategoryItem(
      icon: Icons.people_outline,
      title: 'People',
      subtitle: 'Keep track of people',
    ),
    _CategoryItem(
      icon: Icons.description_outlined,
      title: 'Notes',
      subtitle: 'Write and organize',
    ),
    _CategoryItem(
      icon: Icons.shopping_cart_outlined,
      title: 'Want to Buy',
      subtitle: 'Save things you want',
    ),
    _CategoryItem(
      icon: Icons.language,
      title: 'Website',
      subtitle: 'Save useful links',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _initShareHandling();
  }

  void _initShareHandling() {
    if (widget.initialSharedUrl != null &&
        widget.initialSharedUrl!.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _openShareDestinationSheet(
            sharedUrl: widget.initialSharedUrl,
            sharedTitle: widget.initialSharedTitle,
          );
        }
      });
      return;
    }

    // Web Share Target / query-parameter share handling
    final params = Uri.base.queryParameters;
    final sharedParam = params['url'] ?? params['text'];
    if (sharedParam != null && sharedParam.trim().isNotEmpty) {
      final extracted = extractFirstUrl(sharedParam) ?? sharedParam.trim();
      final titleParam = params['title']?.trim();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _openShareDestinationSheet(
            sharedUrl: extracted,
            sharedTitle: titleParam,
          );
        }
      });
    }

    // Android ACTION_SEND share intent handling
    if (!kIsWeb) {
      _shareChannel.setMethodCallHandler((call) async {
        if (call.method == 'onSharedText' && call.arguments is String) {
          final raw = (call.arguments as String).trim();
          if (raw.isNotEmpty && mounted) {
            final extracted = extractFirstUrl(raw) ?? raw;
            _openShareDestinationSheet(sharedUrl: extracted);
          }
        }
      });
      _shareChannel.invokeMethod<String>('getInitialSharedText').then((raw) {
        if (raw != null && raw.trim().isNotEmpty && mounted) {
          final extracted = extractFirstUrl(raw) ?? raw.trim();
          _openShareDestinationSheet(sharedUrl: extracted);
        }
      }).catchError((_) {});
    }
  }

  void _openTab(
    String title, {
    String? sharedUrl,
    String? sharedTitle,
  }) {
    if (title == 'People') {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PeopleAppScreen(
            onOpenAbout: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AboutScreen(),
                ),
              );
            },
            initialSharedUrl: sharedUrl,
          ),
        ),
      );
      return;
    }
    if (title == 'Want to Buy') {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => WantToBuyScreen(
            initialSharedUrl: sharedUrl,
            initialSharedTitle: sharedTitle,
          ),
        ),
      );
      return;
    }
    if (title == 'Website') {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => WebsiteScreen(
            initialSharedUrl: sharedUrl,
            initialSharedTitle: sharedTitle,
          ),
        ),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$title tab coming soon'),
        duration: const Duration(seconds: 2),
        backgroundColor: const Color(0xFF1C1C1E),
      ),
    );
  }

  Future<void> _openShareDestinationSheet({
    String? sharedUrl,
    String? sharedTitle,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF111111),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: Color(0xFF242424), width: 1),
      ),
      builder: (_) => _ShareDestinationSheet(
        categories: _categories,
        initialUrl: sharedUrl,
        initialTitle: sharedTitle,
        onSelectDestination: (tabTitle, url, title) {
          _openTab(
            tabTitle,
            sharedUrl: url,
            sharedTitle: title,
          );
        },
      ),
    );
  }

  void _openProfile() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfileScreen(
          initialName: _profileName,
          initialImageBytes: _profileImageBytes,
          onProfileChanged: (name, imageBytes) {
            setState(() {
              _profileName = name;
              _profileImageBytes = imageBytes;
            });
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: SizedBox(
          width: 64,
          height: 64,
          child: FloatingActionButton(
            key: const Key('home_add_fab'),
            onPressed: () => _openShareDestinationSheet(),
            elevation: 0,
            highlightElevation: 0,
            backgroundColor: const Color(0xFFF2F2F2),
            foregroundColor: Colors.black,
            shape: const CircleBorder(),
            child: const Icon(Icons.add, size: 30),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SearchPill(
                profileImageBytes: _profileImageBytes,
                onProfileTap: _openProfile,
              ),
              const SizedBox(height: 32),
              const Text(
                'START ADDING',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Everything stays on your device.',
                style: TextStyle(
                  color: Color(0xFF8E8E93),
                  fontSize: 14.5,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 24),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _categories.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  mainAxisExtent: 126,
                ),
                itemBuilder: (context, index) {
                  final item = _categories[index];
                  return _CategoryCard(
                    icon: item.icon,
                    title: item.title,
                    subtitle: item.subtitle,
                    onTap: (item.title == 'People' ||
                            item.title == 'Want to Buy' ||
                            item.title == 'Website')
                        ? () => _openTab(item.title)
                        : null,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchPill extends StatelessWidget {
  const _SearchPill({
    required this.profileImageBytes,
    required this.onProfileTap,
  });

  final Uint8List? profileImageBytes;
  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 54,
      padding: const EdgeInsets.only(left: 20, right: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF121212),
        borderRadius: BorderRadius.circular(32),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Search',
            style: TextStyle(
              color: Color(0xFF8E8E93),
              fontSize: 16,
              fontWeight: FontWeight.w400,
            ),
          ),
          GestureDetector(
            key: const Key('profile_avatar_button'),
            onTap: onProfileTap,
            child: Container(
              width: 38,
              height: 38,
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white,
                  width: 1.5,
                ),
              ),
              child: ClipOval(
                child: profileImageBytes != null
                    ? Image.memory(
                        profileImageBytes!,
                        fit: BoxFit.cover,
                      )
                    : const ColoredBox(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF0E0E0E),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: const Color(0xFF242424),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: Colors.white,
              size: 24,
            ),
            const SizedBox(height: 12),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF8E8E93),
                fontSize: 11.8,
                fontWeight: FontWeight.w400,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.initialName,
    required this.initialImageBytes,
    required this.onProfileChanged,
  });

  final String initialName;
  final Uint8List? initialImageBytes;
  final void Function(String name, Uint8List? imageBytes) onProfileChanged;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late String _name;
  Uint8List? _imageBytes;

  @override
  void initState() {
    super.initState();
    _name = widget.initialName;
    _imageBytes = widget.initialImageBytes;
  }

  Future<void> _openEditProfileSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF111111),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: Color(0xFF242424), width: 1),
      ),
      builder: (_) => _EditProfileSheet(
        initialName: _name,
        initialImageBytes: _imageBytes,
        onSave: (updatedName, updatedImage) {
          setState(() {
            _name = updatedName;
            _imageBytes = updatedImage;
          });
          widget.onProfileChanged(updatedName, updatedImage);
        },
      ),
    );
  }

  Future<void> _launchExternal(String url) async {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _shareApp() async {
    const shareText =
        'Check out Data Vault — Everything stays on your device: https://akashvp000999.github.io/data_vault/';
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: shareText,
          subject: 'Data Vault',
        ),
      );
    } catch (_) {
      await Clipboard.setData(
        const ClipboardData(
          text: 'https://akashvp000999.github.io/data_vault/',
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('App link copied to clipboard'),
          duration: Duration(seconds: 2),
          backgroundColor: Color(0xFF1C1C1E),
        ),
      );
    }
  }

  void _openAbout() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AboutScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 18,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF0E0E0E),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFF242424),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: _openEditProfileSheet,
                      child: CircleAvatar(
                        radius: 33,
                        backgroundColor: const Color(0xFF242424),
                        backgroundImage: _imageBytes != null
                            ? MemoryImage(_imageBytes!)
                            : null,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_name.isNotEmpty) ...[
                            Text(
                              _name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 5),
                          ],
                          Row(
                            children: const [
                              Icon(
                                Icons.verified,
                                size: 15,
                                color: Color(0xFFB0B0B0),
                              ),
                              SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Premium · Personal',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Color(0xFFB0B0B0),
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      key: const Key('edit_profile_button'),
                      onPressed: _openEditProfileSheet,
                      icon: const Icon(
                        Icons.edit_outlined,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF0E0E0E),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFF242424),
                    width: 1,
                  ),
                ),
                child: Column(
                  children: [
                    const _ProfileMenuRow(
                      icon: Icons.save_outlined,
                      label: 'Save backup',
                    ),
                    const _MenuDivider(),
                    _ProfileMenuRow(
                      icon: Icons.star_border,
                      label: 'Rate app',
                      onTap: () => _launchExternal(
                        'https://github.com/akashvp000999/data_vault',
                      ),
                    ),
                    const _MenuDivider(),
                    _ProfileMenuRow(
                      icon: Icons.chat_bubble_outline,
                      label: 'Send feedback',
                      onTap: () => _launchExternal(
                        'https://github.com/akashvp000999/data_vault/issues/new',
                      ),
                    ),
                    const _MenuDivider(),
                    _ProfileMenuRow(
                      icon: Icons.ios_share,
                      label: 'Share',
                      onTap: _shareApp,
                    ),
                    const _MenuDivider(),
                    _ProfileMenuRow(
                      icon: Icons.info_outline,
                      label: 'About',
                      onTap: _openAbout,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuDivider extends StatelessWidget {
  const _MenuDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(
      height: 1,
      thickness: 1,
      color: Color(0xFF1E1E1E),
      indent: 20,
      endIndent: 20,
    );
  }
}

class _ProfileMenuRow extends StatelessWidget {
  const _ProfileMenuRow({
    required this.icon,
    required this.label,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap ?? () {},
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        child: Row(
          children: [
            Icon(
              icon,
              color: Colors.white,
              size: 22,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: Color(0xFF8E8E93),
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}

class _EditProfileSheet extends StatefulWidget {
  const _EditProfileSheet({
    required this.initialName,
    required this.initialImageBytes,
    required this.onSave,
  });

  final String initialName;
  final Uint8List? initialImageBytes;
  final void Function(String name, Uint8List? imageBytes) onSave;

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  late final TextEditingController _nameController;
  Uint8List? _draftImage;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _draftImage = widget.initialImageBytes;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFF3A3A3C),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Edit Profile',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: () async {
                final picker = ImagePicker();
                final file = await picker.pickImage(
                  source: ImageSource.gallery,
                  maxWidth: 512,
                  maxHeight: 512,
                  imageQuality: 85,
                );
                if (file != null && mounted) {
                  final bytes = await file.readAsBytes();
                  setState(() {
                    _draftImage = bytes;
                  });
                }
              },
              child: Stack(
                alignment: Alignment.bottomRight,
                children: [
                  CircleAvatar(
                    radius: 42,
                    backgroundColor: const Color(0xFF242424),
                    backgroundImage:
                        _draftImage != null ? MemoryImage(_draftImage!) : null,
                    child: _draftImage == null
                        ? const Icon(
                            Icons.person_outline,
                            color: Color(0xFF8E8E93),
                            size: 36,
                          )
                        : null,
                  ),
                  Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.camera_alt_outlined,
                      color: Colors.black,
                      size: 16,
                    ),
                  ),
                ],
              ),
            ),
            if (_draftImage != null) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: () {
                  setState(() {
                    _draftImage = null;
                  });
                },
                child: const Text(
                  'Remove photo',
                  style: TextStyle(
                    color: Color(0xFF8E8E93),
                    fontSize: 13,
                  ),
                ),
              ),
            ] else
              const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              style: const TextStyle(color: Colors.white, fontSize: 15.5),
              cursorColor: Colors.white,
              decoration: InputDecoration(
                hintText: 'Your name',
                hintStyle: const TextStyle(color: Color(0xFF6E6E73)),
                filled: true,
                fillColor: const Color(0xFF1A1A1A),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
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
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: () {
                  widget.onSave(_nameController.text.trim(), _draftImage);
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
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const String _instagramUrl = 'https://www.instagram.com/akashvp09';
  static const String _githubUrl = 'https://github.com/akashvp000999';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'About',
          style: TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF0E0E0E),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF242424), width: 1),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.asset(
                            'assets/logo.png',
                            width: 52,
                            height: 52,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'Data Vault',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              SizedBox(height: 3),
                              Text(
                                'Everything stays on your device.',
                                style: TextStyle(
                                  color: Color(0xFF8E8E93),
                                  fontSize: 13.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: Color(0xFF1E1E1E),
                    ),
                    const SizedBox(height: 14),
                    const _AboutDetailRow(label: 'Version', value: '1.0.0'),
                    const SizedBox(height: 10),
                    const _AboutDetailRow(label: 'Build', value: '1'),
                    const SizedBox(height: 10),
                    const _AboutDetailRow(
                      label: 'Platform',
                      value: 'Web · Android · iOS',
                    ),
                    const SizedBox(height: 10),
                    const _AboutDetailRow(
                      label: 'Storage',
                      value: 'On-device only',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF0E0E0E),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF242424), width: 1),
                ),
                child: Column(
                  children: [
                    InkWell(
                      key: const Key('creator_instagram_link'),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(20),
                      ),
                      onTap: () async {
                        await launchUrl(
                          Uri.parse(_instagramUrl),
                          mode: LaunchMode.externalApplication,
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 18,
                        ),
                        child: Row(
                          children: [
                            const _InstagramIcon(size: 24, color: Colors.white),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: const [
                                  Text(
                                    'Creator',
                                    style: TextStyle(
                                      color: Color(0xFF8E8E93),
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    '@akashvp09',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.open_in_new,
                              color: Color(0xFF8E8E93),
                              size: 19,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const _MenuDivider(),
                    InkWell(
                      key: const Key('creator_github_link'),
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(20),
                      ),
                      onTap: () async {
                        await launchUrl(
                          Uri.parse(_githubUrl),
                          mode: LaunchMode.externalApplication,
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 18,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.code,
                              color: Colors.white,
                              size: 24,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: const [
                                  Text(
                                    'GitHub',
                                    style: TextStyle(
                                      color: Color(0xFF8E8E93),
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'akashvp000999',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.open_in_new,
                              color: Color(0xFF8E8E93),
                              size: 19,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AboutDetailRow extends StatelessWidget {
  const _AboutDetailRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF8E8E93),
            fontSize: 14,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _InstagramIcon extends StatelessWidget {
  const _InstagramIcon({
    required this.size,
    required this.color,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _InstagramIconPainter(color: color),
      ),
    );
  }
}

class _InstagramIconPainter extends CustomPainter {
  const _InstagramIconPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.085
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final inset = size.width * 0.08;
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        inset,
        inset,
        size.width - inset * 2,
        size.height - inset * 2,
      ),
      Radius.circular(size.width * 0.26),
    );
    canvas.drawRRect(rect, stroke);

    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(center, size.width * 0.21, stroke);

    final dotPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(size.width * 0.72, size.height * 0.28),
      size.width * 0.055,
      dotPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _InstagramIconPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _ShareDestinationSheet extends StatefulWidget {
  const _ShareDestinationSheet({
    required this.categories,
    required this.onSelectDestination,
    this.initialUrl,
    this.initialTitle,
  });

  final List<_CategoryItem> categories;
  final String? initialUrl;
  final String? initialTitle;
  final void Function(String tabTitle, String? url, String? title)
      onSelectDestination;

  @override
  State<_ShareDestinationSheet> createState() => _ShareDestinationSheetState();
}

class _ShareDestinationSheetState extends State<_ShareDestinationSheet> {
  late final TextEditingController _urlController;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: widget.initialUrl ?? '');
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final parsed = parseLinkInfo(_urlController.text, fallbackSuffix: '');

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
            const Text(
              'Where to add?',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('shared_link_input'),
              controller: _urlController,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(color: Colors.white, fontSize: 14.5),
              cursorColor: Colors.white,
              decoration: InputDecoration(
                hintText: 'Paste link (optional)',
                hintStyle: const TextStyle(color: Color(0xFF6E6E73)),
                filled: true,
                fillColor: const Color(0xFF1A1A1A),
                suffixIcon: IconButton(
                  tooltip: 'Paste',
                  onPressed: () async {
                    final data = await Clipboard.getData(Clipboard.kTextPlain);
                    final text = data?.text?.trim() ?? '';
                    if (text.isNotEmpty) {
                      setState(() {
                        _urlController.text = text;
                      });
                    }
                  },
                  icon: const Icon(
                    Icons.content_paste,
                    color: Color(0xFF8E8E93),
                    size: 20,
                  ),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
              ),
            ),
            if (parsed != null) ...[
              const SizedBox(height: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF181818),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF2C2C2E)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.link, color: Colors.white, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${parsed.suggestedName} · ${parsed.host}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFD1D1D6),
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            ...widget.categories.map((cat) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  key: Key('share_dest_${cat.title}'),
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    final raw = _urlController.text.trim();
                    final url = raw.isNotEmpty
                        ? (extractFirstUrl(raw) ?? raw)
                        : null;
                    Navigator.of(context).pop();
                    widget.onSelectDestination(
                      cat.title,
                      url,
                      widget.initialTitle,
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E0E0E),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF242424)),
                    ),
                    child: Row(
                      children: [
                        Icon(cat.icon, color: Colors.white, size: 22),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                cat.title,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                cat.subtitle,
                                style: const TextStyle(
                                  color: Color(0xFF8E8E93),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right,
                          color: Color(0xFF8E8E93),
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
