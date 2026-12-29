import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class PersonInfoEntry {
  const PersonInfoEntry({
    required this.id,
    required this.title,
    required this.content,
    required this.type, // 'note' or 'link'
    required this.createdAt,
  });

  final String id;
  final String title;
  final String content;
  final String type;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'content': content,
        'type': type,
        'createdAt': createdAt.toIso8601String(),
      };

  factory PersonInfoEntry.fromJson(Map<String, dynamic> json) =>
      PersonInfoEntry(
        id: json['id'] as String,
        title: (json['title'] as String?) ?? '',
        content: (json['content'] as String?) ?? '',
        type: (json['type'] as String?) ?? 'note',
        createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
            DateTime.now(),
      );
}

class CustomFieldEntry {
  const CustomFieldEntry({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  Map<String, dynamic> toJson() => {'label': label, 'value': value};

  factory CustomFieldEntry.fromJson(Map<String, dynamic> json) =>
      CustomFieldEntry(
        label: (json['label'] as String?) ?? '',
        value: (json['value'] as String?) ?? '',
      );
}

class PersonProfile {
  const PersonProfile({
    required this.id,
    required this.name,
    required this.role,
    required this.location,
    required this.isFavourite,
    required this.updatedAt,
    this.upcomingDate,
    this.avatarBase64,
    this.customFields = const [],
    this.entries = const [],
    this.isDeleted = false,
  });

  final String id;
  final String name;
  final String role;
  final String location;
  final bool isFavourite;
  final DateTime updatedAt;
  final String? upcomingDate;
  final String? avatarBase64;
  final List<CustomFieldEntry> customFields;
  final List<PersonInfoEntry> entries;
  final bool isDeleted;

  bool get isIncomplete =>
      role.trim().isEmpty || location.trim().isEmpty || (entries.isEmpty && customFields.isEmpty);

  PersonProfile copyWith({
    String? name,
    String? role,
    String? location,
    bool? isFavourite,
    DateTime? updatedAt,
    String? upcomingDate,
    String? avatarBase64,
    bool clearAvatar = false,
    List<CustomFieldEntry>? customFields,
    List<PersonInfoEntry>? entries,
    bool? isDeleted,
  }) {
    return PersonProfile(
      id: id,
      name: name ?? this.name,
      role: role ?? this.role,
      location: location ?? this.location,
      isFavourite: isFavourite ?? this.isFavourite,
      updatedAt: updatedAt ?? this.updatedAt,
      upcomingDate: upcomingDate ?? this.upcomingDate,
      avatarBase64: clearAvatar ? null : (avatarBase64 ?? this.avatarBase64),
      customFields: customFields ?? this.customFields,
      entries: entries ?? this.entries,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'role': role,
        'location': location,
        'isFavourite': isFavourite,
        'updatedAt': updatedAt.toIso8601String(),
        'upcomingDate': upcomingDate,
        'avatarBase64': avatarBase64,
        'customFields': customFields.map((e) => e.toJson()).toList(),
        'entries': entries.map((e) => e.toJson()).toList(),
        'isDeleted': isDeleted,
      };

  factory PersonProfile.fromJson(Map<String, dynamic> json) => PersonProfile(
        id: json['id'] as String,
        name: (json['name'] as String?) ?? '',
        role: (json['role'] as String?) ?? '',
        location: (json['location'] as String?) ?? '',
        isFavourite: (json['isFavourite'] as bool?) ?? false,
        updatedAt: DateTime.tryParse((json['updatedAt'] as String?) ?? '') ??
            DateTime.now(),
        upcomingDate: json['upcomingDate'] as String?,
        avatarBase64: json['avatarBase64'] as String?,
        customFields: ((json['customFields'] as List<dynamic>?) ?? const [])
            .map((e) => CustomFieldEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
        entries: ((json['entries'] as List<dynamic>?) ?? const [])
            .map((e) => PersonInfoEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
        isDeleted: (json['isDeleted'] as bool?) ?? false,
      );
}

class MediaFileItem {
  const MediaFileItem({
    required this.id,
    required this.name,
    required this.sizeBytes,
    required this.category, // 'photo', 'document', 'audio', 'other'
    required this.uploadedAt,
    this.personId,
    this.previewBase64,
    this.isDeleted = false,
  });

  final String id;
  final String name;
  final int sizeBytes;
  final String category;
  final DateTime uploadedAt;
  final String? personId;
  final String? previewBase64;
  final bool isDeleted;

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(0)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  MediaFileItem copyWith({bool? isDeleted}) => MediaFileItem(
        id: id,
        name: name,
        sizeBytes: sizeBytes,
        category: category,
        uploadedAt: uploadedAt,
        personId: personId,
        previewBase64: previewBase64,
        isDeleted: isDeleted ?? this.isDeleted,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'sizeBytes': sizeBytes,
        'category': category,
        'uploadedAt': uploadedAt.toIso8601String(),
        'personId': personId,
        'previewBase64': previewBase64,
        'isDeleted': isDeleted,
      };

  factory MediaFileItem.fromJson(Map<String, dynamic> json) => MediaFileItem(
        id: json['id'] as String,
        name: (json['name'] as String?) ?? 'File',
        sizeBytes: (json['sizeBytes'] as int?) ?? 0,
        category: (json['category'] as String?) ?? 'other',
        uploadedAt: DateTime.tryParse((json['uploadedAt'] as String?) ?? '') ??
            DateTime.now(),
        personId: json['personId'] as String?,
        previewBase64: json['previewBase64'] as String?,
        isDeleted: (json['isDeleted'] as bool?) ?? false,
      );
}

class _RecentUploadItem {
  const _RecentUploadItem({
    required this.title,
    required this.subtitle,
    required this.timestamp,
    required this.kind, // 'person', 'pdf', 'photo', 'file', 'note', 'link'
    this.person,
    this.file,
  });

  final String title;
  final String subtitle;
  final DateTime timestamp;
  final String kind;
  final PersonProfile? person;
  final MediaFileItem? file;
}

class PeopleAppScreen extends StatefulWidget {
  const PeopleAppScreen({
    super.key,
    required this.onOpenAbout,
    this.initialSharedUrl,
  });

  final VoidCallback onOpenAbout;
  final String? initialSharedUrl;

  @override
  State<PeopleAppScreen> createState() => _PeopleAppScreenState();
}

class _PeopleAppScreenState extends State<PeopleAppScreen> {
  static const String _peopleKey = 'my_people_profiles_v1';
  static const String _filesKey = 'my_people_files_v1';

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // Navigation: 0 = Dashboard (Home), 1 = People, 2 = Search, 3 = Documents & Media, 4 = Recycle Bin
  int _activeSection = 0;
  int _peopleFilter = 0; // 0 = All, 1 = Favourites, 2 = Incomplete
  bool _sortByName = false;

  String _searchQuery = '';
  int _searchTypeFilter = 0; // 0=All, 1=People, 2=Notes, 3=Files, 4=Links, 5=Fields
  String? _searchFieldFilter;

  int _mediaFilter = 0; // 0=All, 1=Photos, 2=Documents, 3=Audio, 4=Other

  List<PersonProfile> _people = [];
  List<MediaFileItem> _files = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData().then((_) {
      if (mounted &&
          widget.initialSharedUrl != null &&
          widget.initialSharedUrl!.trim().isNotEmpty) {
        _openAddInfoDialog(prefillLink: widget.initialSharedUrl!.trim());
      }
    });
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final rawPeople = prefs.getString(_peopleKey);
    final rawFiles = prefs.getString(_filesKey);

    if (rawPeople != null && rawPeople.isNotEmpty) {
      try {
        final list = jsonDecode(rawPeople) as List<dynamic>;
        _people = list
            .map((e) => PersonProfile.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {}
    }

    if (rawFiles != null && rawFiles.isNotEmpty) {
      try {
        final list = jsonDecode(rawFiles) as List<dynamic>;
        _files = list
            .map((e) => MediaFileItem.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {}
    }

    if (mounted) {
      setState(() {
        _loading = false;
      });
    }
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _peopleKey,
      jsonEncode(_people.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(
      _filesKey,
      jsonEncode(_files.map((e) => e.toJson()).toList()),
    );
  }

  List<PersonProfile> get _activePeople =>
      _people.where((p) => !p.isDeleted).toList();

  List<PersonProfile> get _deletedPeople =>
      _people.where((p) => p.isDeleted).toList();

  List<MediaFileItem> get _activeFiles =>
      _files.where((f) => !f.isDeleted).toList();

  List<MediaFileItem> get _deletedFiles =>
      _files.where((f) => f.isDeleted).toList();

  String _relativeTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  List<_RecentUploadItem> get _recentUploaded {
    final items = <_RecentUploadItem>[];

    for (final p in _activePeople) {
      items.add(
        _RecentUploadItem(
          title: p.name,
          subtitle:
              '${_relativeTime(p.updatedAt)}${p.role.isNotEmpty ? ' · ${p.role}' : ' · Person'}',
          timestamp: p.updatedAt,
          kind: 'person',
          person: p,
        ),
      );
      for (final entry in p.entries) {
        items.add(
          _RecentUploadItem(
            title: entry.title.isNotEmpty ? entry.title : entry.content,
            subtitle:
                '${_relativeTime(entry.createdAt)} · ${entry.type == 'link' ? 'Link' : 'Note'} · ${p.name}',
            timestamp: entry.createdAt,
            kind: entry.type,
            person: p,
          ),
        );
      }
    }

    for (final f in _activeFiles) {
      final isPdf = f.name.toLowerCase().endsWith('.pdf');
      items.add(
        _RecentUploadItem(
          title: f.name,
          subtitle:
              '${_relativeTime(f.uploadedAt)} · ${isPdf ? 'PDF' : f.category[0].toUpperCase() + f.category.substring(1)} · ${f.formattedSize}',
          timestamp: f.uploadedAt,
          kind: isPdf
              ? 'pdf'
              : (f.category == 'photo' ? 'photo' : 'file'),
          file: f,
        ),
      );
    }

    items.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return items;
  }

  Future<void> _openAddOrEditPerson({PersonProfile? existing}) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF111111),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: Color(0xFF242424)),
      ),
      builder: (_) => _AddPersonSheet(
        existing: existing,
        onSave: (person) {
          setState(() {
            if (existing != null) {
              final idx = _people.indexWhere((p) => p.id == existing.id);
              if (idx != -1) _people[idx] = person;
            } else {
              _people.insert(0, person);
            }
          });
          _saveData();
        },
      ),
    );
  }

  Future<void> _openAddInfoDialog({String? prefillLink, PersonProfile? target}) async {
    final active = _activePeople;
    if (active.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add a person first to attach info or links'),
          backgroundColor: Color(0xFF1C1C1E),
        ),
      );
      await _openAddOrEditPerson();
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF111111),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: Color(0xFF242424)),
      ),
      builder: (_) => _AddInfoSheet(
        people: active,
        initialPerson: target ?? active.first,
        prefillLink: prefillLink,
        onSave: (personId, entry) {
          setState(() {
            final idx = _people.indexWhere((p) => p.id == personId);
            if (idx != -1) {
              final p = _people[idx];
              _people[idx] = p.copyWith(
                updatedAt: DateTime.now(),
                entries: [entry, ...p.entries],
              );
            }
          });
          _saveData();
        },
      ),
    );
  }

  Future<void> _openAddCustomFieldDialog({PersonProfile? target}) async {
    final active = _activePeople;
    if (active.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add a person first to add custom fields'),
          backgroundColor: Color(0xFF1C1C1E),
        ),
      );
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF111111),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: Color(0xFF242424)),
      ),
      builder: (_) => _AddCustomFieldSheet(
        people: active,
        initialPerson: target ?? active.first,
        onSave: (personId, field) {
          setState(() {
            final idx = _people.indexWhere((p) => p.id == personId);
            if (idx != -1) {
              final p = _people[idx];
              _people[idx] = p.copyWith(
                updatedAt: DateTime.now(),
                customFields: [...p.customFields, field],
              );
            }
          });
          _saveData();
        },
      ),
    );
  }

  Future<void> _pickAndAddFile({String? personId}) async {
    final files = await FilePicker.pickFiles();
    if (files.isEmpty) return;

    final picked = files.first;
    final lower = picked.name.toLowerCase();
    String category = 'other';
    if (lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.webp') ||
        lower.endsWith('.gif')) {
      category = 'photo';
    } else if (lower.endsWith('.pdf') ||
        lower.endsWith('.doc') ||
        lower.endsWith('.docx') ||
        lower.endsWith('.txt') ||
        lower.endsWith('.csv') ||
        lower.endsWith('.xlsx')) {
      category = 'document';
    } else if (lower.endsWith('.mp3') ||
        lower.endsWith('.wav') ||
        lower.endsWith('.m4a') ||
        lower.endsWith('.aac')) {
      category = 'audio';
    }

    String? previewBase64;
    if (category == 'photo') {
      final bytes = await picked.readAsBytes();
      previewBase64 = base64Encode(bytes);
    }

    final sizeBytes = (await picked.length()) ?? 0;

    final item = MediaFileItem(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: picked.name,
      sizeBytes: sizeBytes,
      category: category,
      uploadedAt: DateTime.now(),
      personId: personId,
      previewBase64: previewBase64,
    );

    setState(() {
      _files.insert(0, item);
    });
    _saveData();
  }

  void _openCreateSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF141414),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: Color(0xFF242424)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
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
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Create',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(sheetCtx).pop(),
                      icon: const Icon(Icons.close, color: Color(0xFF8E8E93)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _CreateTile(
                        highlighted: true,
                        icon: Icons.person_add_outlined,
                        title: 'Add Person',
                        subtitle: 'New contact profile',
                        onTap: () {
                          Navigator.of(sheetCtx).pop();
                          _openAddOrEditPerson();
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _CreateTile(
                        highlighted: false,
                        icon: Icons.edit_note_outlined,
                        title: 'Add Information',
                        subtitle: 'Notes, links, fields',
                        onTap: () {
                          Navigator.of(sheetCtx).pop();
                          _openAddInfoDialog();
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _CreateSmallTile(
                        icon: Icons.note_add_outlined,
                        title: 'Add File',
                        onTap: () {
                          Navigator.of(sheetCtx).pop();
                          _pickAndAddFile();
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _CreateSmallTile(
                        icon: Icons.checklist_outlined,
                        title: 'Custom Field',
                        onTap: () {
                          Navigator.of(sheetCtx).pop();
                          _openAddCustomFieldDialog();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openImportExportSheet() {
    final backupJson = jsonEncode({
      'people': _people.map((e) => e.toJson()).toList(),
      'files': _files.map((e) => e.toJson()).toList(),
    });
    final importController = TextEditingController();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF111111),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: Color(0xFF242424)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Import / Export',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton.icon(
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    await Clipboard.setData(ClipboardData(text: backupJson));
                    if (!ctx.mounted) return;
                    Navigator.of(ctx).pop();
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text('Backup JSON copied to clipboard'),
                        backgroundColor: Color(0xFF1C1C1E),
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy_outlined, size: 18),
                  label: const Text('Export Backup JSON'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: importController,
                maxLines: 3,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Paste exported JSON here to import',
                  hintStyle: const TextStyle(color: Color(0xFF6E6E73)),
                  filled: true,
                  fillColor: const Color(0xFF1A1A1A),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFF2C2C2E)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton(
                  onPressed: () {
                    try {
                      final decoded =
                          jsonDecode(importController.text.trim())
                              as Map<String, dynamic>;
                      final importedPeople =
                          ((decoded['people'] as List<dynamic>?) ?? const [])
                              .map((e) => PersonProfile.fromJson(
                                  e as Map<String, dynamic>))
                              .toList();
                      final importedFiles =
                          ((decoded['files'] as List<dynamic>?) ?? const [])
                              .map((e) => MediaFileItem.fromJson(
                                  e as Map<String, dynamic>))
                              .toList();
                      setState(() {
                        _people = importedPeople;
                        _files = importedFiles;
                      });
                      _saveData();
                      Navigator.of(ctx).pop();
                    } catch (_) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Invalid backup JSON'),
                          backgroundColor: Color(0xFF1C1C1E),
                        ),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFF3A3A3C)),
                  ),
                  child: const Text('Import Backup JSON'),
                ),
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(importController.dispose);
  }

  void _openPersonDetail(PersonProfile person) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _PersonDetailScreen(
          person: person,
          files: _activeFiles.where((f) => f.personId == person.id).toList(),
          onToggleFavourite: () {
            setState(() {
              final idx = _people.indexWhere((p) => p.id == person.id);
              if (idx != -1) {
                _people[idx] = _people[idx].copyWith(
                  isFavourite: !_people[idx].isFavourite,
                  updatedAt: DateTime.now(),
                );
              }
            });
            _saveData();
          },
          onEdit: () => _openAddOrEditPerson(existing: person),
          onAddInfo: () => _openAddInfoDialog(target: person),
          onAddField: () => _openAddCustomFieldDialog(target: person),
          onAddFile: () => _pickAndAddFile(personId: person.id),
          onDelete: () {
            setState(() {
              final idx = _people.indexWhere((p) => p.id == person.id);
              if (idx != -1) {
                _people[idx] = _people[idx].copyWith(isDeleted: true);
              }
            });
            _saveData();
            Navigator.of(context).pop();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.black,
      drawer: _buildHamburgerDrawer(),
      bottomNavigationBar: _buildBottomNav(),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : _buildBody(),
    );
  }

  Widget _buildHamburgerDrawer() {
    final recycleCount = _deletedPeople.length + _deletedFiles.length;
    return Drawer(
      backgroundColor: const Color(0xFF0A0A0A),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 4, 16),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1A1A),
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFF2C2C2E)),
                    ),
                    child: const Icon(
                      Icons.storage_outlined,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'My People',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Personal Information Manager',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Color(0xFF8E8E93),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: Color(0xFF8E8E93)),
                  ),
                ],
              ),
            ),
            _DrawerItem(
              icon: Icons.home_outlined,
              label: 'Dashboard',
              selected: _activeSection == 0,
              onTap: () {
                Navigator.of(context).pop();
                setState(() => _activeSection = 0);
              },
            ),
            _DrawerItem(
              icon: Icons.people_outline,
              label: 'People',
              selected: _activeSection == 1,
              onTap: () {
                Navigator.of(context).pop();
                setState(() => _activeSection = 1);
              },
            ),
            _DrawerItem(
              icon: Icons.search,
              label: 'Search',
              selected: _activeSection == 2,
              onTap: () {
                Navigator.of(context).pop();
                setState(() => _activeSection = 2);
              },
            ),
            _DrawerItem(
              icon: Icons.folder_outlined,
              label: 'Documents & Media',
              selected: _activeSection == 3,
              onTap: () {
                Navigator.of(context).pop();
                setState(() => _activeSection = 3);
              },
            ),
            _DrawerItem(
              icon: Icons.delete_outline,
              label: recycleCount > 0
                  ? 'Recycle Bin ($recycleCount)'
                  : 'Recycle Bin',
              selected: _activeSection == 4,
              onTap: () {
                Navigator.of(context).pop();
                setState(() => _activeSection = 4);
              },
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              child: Divider(height: 1, color: Color(0xFF1F1F1F)),
            ),
            _DrawerItem(
              icon: Icons.import_export_outlined,
              label: 'Import / Export',
              selected: false,
              onTap: () {
                Navigator.of(context).pop();
                _openImportExportSheet();
              },
            ),
            _DrawerItem(
              icon: Icons.info_outline,
              label: 'About',
              selected: false,
              onTap: () {
                Navigator.of(context).pop();
                widget.onOpenAbout();
              },
            ),
            _DrawerItem(
              icon: Icons.arrow_back,
              label: 'Back to Data Vault',
              selected: false,
              onTap: () {
                Navigator.of(context).pop();
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF0A0A0A),
        border: Border(top: BorderSide(color: Color(0xFF1E1E1E))),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 66,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _BottomNavButton(
                icon: Icons.home_outlined,
                activeIcon: Icons.home,
                label: 'Home',
                selected: _activeSection == 0,
                onTap: () => setState(() => _activeSection = 0),
              ),
              _BottomNavButton(
                icon: Icons.people_outline,
                activeIcon: Icons.people,
                label: 'People',
                selected: _activeSection == 1,
                onTap: () => setState(() => _activeSection = 1),
              ),
              GestureDetector(
                key: const Key('people_center_add_btn'),
                onTap: _openCreateSheet,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1A1A),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFF2E2E30)),
                  ),
                  child: const Icon(Icons.add, color: Colors.white, size: 24),
                ),
              ),
              _BottomNavButton(
                icon: Icons.search,
                activeIcon: Icons.search,
                label: 'Search',
                selected: _activeSection == 2,
                onTap: () => setState(() => _activeSection = 2),
              ),
              _BottomNavButton(
                icon: Icons.menu,
                activeIcon: Icons.menu,
                label: 'Menu',
                selected: _activeSection >= 3,
                onTap: () => _scaffoldKey.currentState?.openDrawer(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    switch (_activeSection) {
      case 0:
        return _buildDashboard();
      case 1:
        return _buildPeopleGrid();
      case 2:
        return _buildSearch();
      case 3:
        return _buildDocumentsMedia();
      case 4:
        return _buildRecycleBin();
      default:
        return _buildDashboard();
    }
  }

  Widget _buildDashboard() {
    final active = _activePeople;
    final favCount = active.where((p) => p.isFavourite).length;
    final incompleteCount = active.where((p) => p.isIncomplete).length;
    final datesCount = active
        .where((p) => p.upcomingDate != null && p.upcomingDate!.trim().isNotEmpty)
        .length;
    final recents = _recentUploaded;

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  key: const Key('people_drawer_button'),
                  onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                  icon: const Icon(Icons.menu, color: Colors.white),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Dashboard',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _DashboardStatCard(
                    icon: Icons.people_outline,
                    label: 'People',
                    value: '${active.length}',
                    onTap: () => setState(() {
                      _peopleFilter = 0;
                      _activeSection = 1;
                    }),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _DashboardStatCard(
                    icon: Icons.star_border,
                    label: 'Favourites',
                    value: '$favCount',
                    onTap: () => setState(() {
                      _peopleFilter = 1;
                      _activeSection = 1;
                    }),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _DashboardStatCard(
                    icon: Icons.donut_large,
                    label: 'Incomplete',
                    value: '$incompleteCount',
                    onTap: () => setState(() {
                      _peopleFilter = 2;
                      _activeSection = 1;
                    }),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _DashboardStatCard(
                    icon: Icons.calendar_today_outlined,
                    label: 'Upcoming Dates',
                    value: '$datesCount',
                    onTap: () => setState(() {
                      _peopleFilter = 0;
                      _activeSection = 1;
                    }),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'Quick Actions',
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _QuickActionCard(
                    icon: Icons.person_add_outlined,
                    label: 'Add Person',
                    onTap: () => _openAddOrEditPerson(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickActionCard(
                    icon: Icons.edit_note_outlined,
                    label: 'Add Info',
                    onTap: () => _openAddInfoDialog(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickActionCard(
                    icon: Icons.note_add_outlined,
                    label: 'Add File',
                    onTap: () => _pickAndAddFile(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Recent Uploaded',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _activeSection = 3),
                  child: const Text(
                    'View all',
                    style: TextStyle(color: Color(0xFF8E8E93), fontSize: 13.5),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (recents.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF0E0E0E),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFF242424)),
                ),
                child: const Text(
                  'No uploads yet. Add a person, note, link, or file.',
                  style: TextStyle(color: Color(0xFF8E8E93), fontSize: 13.5),
                ),
              )
            else
              ...recents.take(5).map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () {
                          if (item.person != null) {
                            _openPersonDetail(item.person!);
                          } else {
                            setState(() => _activeSection = 3);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0E0E0E),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: const Color(0xFF242424)),
                          ),
                          child: Row(
                            children: [
                              _RecentLeadingIcon(item: item),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      item.subtitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFF8E8E93),
                                        fontSize: 12.5,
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
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildPeopleGrid() {
    final active = _activePeople;
    var filtered = active.where((p) {
      if (_peopleFilter == 1) return p.isFavourite;
      if (_peopleFilter == 2) return p.isIncomplete;
      return true;
    }).toList();

    if (_sortByName) {
      filtered.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
    } else {
      filtered.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    }

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                  icon: const Icon(Icons.menu, color: Colors.white),
                ),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'People',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _openAddOrEditPerson(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add Person'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterPill(
                    label: 'All ${active.length}',
                    selected: _peopleFilter == 0,
                    onTap: () => setState(() => _peopleFilter = 0),
                  ),
                  const SizedBox(width: 8),
                  _FilterPill(
                    label: 'Favourites',
                    selected: _peopleFilter == 1,
                    onTap: () => setState(() => _peopleFilter = 1),
                  ),
                  const SizedBox(width: 8),
                  _FilterPill(
                    label: 'Incomplete',
                    selected: _peopleFilter == 2,
                    onTap: () => setState(() => _peopleFilter = 2),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            InkWell(
              onTap: () => setState(() => _sortByName = !_sortByName),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF141414),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF242424)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.swap_vert, color: Colors.white, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      _sortByName ? 'A–Z' : 'Recent',
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(
                      child: Text(
                        'No people here yet. Tap + Add Person.',
                        style: TextStyle(color: Color(0xFF8E8E93)),
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.only(bottom: 24),
                      itemCount: filtered.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        mainAxisExtent: 235,
                      ),
                      itemBuilder: (context, index) {
                        final person = filtered[index];
                        return _PersonGridCard(
                          person: person,
                          onTap: () => _openPersonDetail(person),
                          onToggleFav: () {
                            setState(() {
                              final idx =
                                  _people.indexWhere((p) => p.id == person.id);
                              if (idx != -1) {
                                _people[idx] = _people[idx].copyWith(
                                  isFavourite: !_people[idx].isFavourite,
                                );
                              }
                            });
                            _saveData();
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearch() {
    final q = _searchQuery.trim().toLowerCase();
    final results = <_RecentUploadItem>[];

    // Collect available custom field labels for Filters
    final allFieldLabels = <String>{};
    for (final p in _activePeople) {
      for (final f in p.customFields) {
        if (f.label.trim().isNotEmpty) allFieldLabels.add(f.label.trim());
      }
    }

    if (q.isNotEmpty || _searchTypeFilter != 0 || _searchFieldFilter != null) {
      for (final p in _activePeople) {
        final matchesPerson = q.isEmpty ||
            p.name.toLowerCase().contains(q) ||
            p.role.toLowerCase().contains(q) ||
            p.location.toLowerCase().contains(q);
        final matchesFieldFilter = _searchFieldFilter == null ||
            p.customFields.any((f) => f.label == _searchFieldFilter);

        if ((_searchTypeFilter == 0 || _searchTypeFilter == 1) &&
            matchesPerson &&
            matchesFieldFilter) {
          results.add(
            _RecentUploadItem(
              title: p.name,
              subtitle:
                  'Person${p.role.isNotEmpty ? ' · ${p.role}' : ''}${p.location.isNotEmpty ? ' · ${p.location}' : ''}',
              timestamp: p.updatedAt,
              kind: 'person',
              person: p,
            ),
          );
        }

        for (final entry in p.entries) {
          final isNote = entry.type == 'note';
          final isLink = entry.type == 'link';
          if (_searchTypeFilter == 2 && !isNote) continue;
          if (_searchTypeFilter == 4 && !isLink) continue;
          if (_searchTypeFilter == 1 ||
              _searchTypeFilter == 3 ||
              _searchTypeFilter == 5) {
            continue;
          }
          if (q.isEmpty ||
              entry.title.toLowerCase().contains(q) ||
              entry.content.toLowerCase().contains(q)) {
            results.add(
              _RecentUploadItem(
                title: entry.title.isNotEmpty ? entry.title : entry.content,
                subtitle: '${isLink ? 'Link' : 'Note'} · ${p.name}',
                timestamp: entry.createdAt,
                kind: entry.type,
                person: p,
              ),
            );
          }
        }

        if (_searchTypeFilter == 0 || _searchTypeFilter == 5) {
          for (final f in p.customFields) {
            if (_searchFieldFilter != null && f.label != _searchFieldFilter) {
              continue;
            }
            if (q.isEmpty ||
                f.label.toLowerCase().contains(q) ||
                f.value.toLowerCase().contains(q)) {
              results.add(
                _RecentUploadItem(
                  title: '${f.label}: ${f.value}',
                  subtitle: 'Custom Field · ${p.name}',
                  timestamp: p.updatedAt,
                  kind: 'note',
                  person: p,
                ),
              );
            }
          }
        }
      }

      if (_searchTypeFilter == 0 || _searchTypeFilter == 3) {
        for (final f in _activeFiles) {
          if (q.isEmpty ||
              f.name.toLowerCase().contains(q) ||
              f.category.toLowerCase().contains(q)) {
            final isPdf = f.name.toLowerCase().endsWith('.pdf');
            results.add(
              _RecentUploadItem(
                title: f.name,
                subtitle: 'File · ${f.formattedSize}',
                timestamp: f.uploadedAt,
                kind: isPdf
                    ? 'pdf'
                    : (f.category == 'photo' ? 'photo' : 'file'),
                file: f,
              ),
            );
          }
        }
      }
    }

    const filterLabels = [
      'All',
      'People',
      'Notes',
      'Files',
      'Links',
      'Fields',
    ];

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => setState(() => _activeSection = 0),
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                ),
                const Expanded(
                  child: Text(
                    'Search',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    showModalBottomSheet<void>(
                      context: context,
                      backgroundColor: const Color(0xFF111111),
                      builder: (ctx) => SafeArea(
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Filter by Custom Field',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (allFieldLabels.isEmpty)
                                const Text(
                                  'No custom fields added yet.',
                                  style: TextStyle(color: Color(0xFF8E8E93)),
                                )
                              else
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    ChoiceChip(
                                      label: const Text('Any field'),
                                      selected: _searchFieldFilter == null,
                                      onSelected: (_) {
                                        setState(
                                            () => _searchFieldFilter = null);
                                        Navigator.of(ctx).pop();
                                      },
                                    ),
                                    ...allFieldLabels.map(
                                      (label) => ChoiceChip(
                                        label: Text(label),
                                        selected: _searchFieldFilter == label,
                                        onSelected: (_) {
                                          setState(
                                              () => _searchFieldFilter = label);
                                          Navigator.of(ctx).pop();
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.tune, size: 17),
                  label: Text(_searchFieldFilter ?? 'Filters'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFF2C2C2E)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('people_search_input'),
              onChanged: (v) => setState(() => _searchQuery = v),
              style: const TextStyle(color: Colors.white, fontSize: 15),
              cursorColor: Colors.white,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search, color: Color(0xFF8E8E93)),
                hintText: 'Search people, notes, files, links, or fields',
                hintStyle: const TextStyle(color: Color(0xFF6E6E73)),
                filled: true,
                fillColor: const Color(0xFF0E0E0E),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: const BorderSide(color: Color(0xFF2C2C2E)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: const BorderSide(color: Color(0xFF2C2C2E)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: const BorderSide(color: Colors.white),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(filterLabels.length, (i) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _FilterPill(
                      label: filterLabels[i],
                      selected: _searchTypeFilter == i,
                      onTap: () => setState(() => _searchTypeFilter = i),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Results (${results.length})',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: results.isEmpty
                  ? Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0E0E0E),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFF242424)),
                      ),
                      child: const Text(
                        'Start typing to search people, notes, files, links, or custom fields, or apply a filter above.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFF8E8E93),
                          fontSize: 14,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.only(bottom: 24),
                      itemCount: results.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = results[index];
                        return InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () {
                            if (item.person != null) {
                              _openPersonDetail(item.person!);
                            } else {
                              setState(() => _activeSection = 3);
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0E0E0E),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0xFF242424)),
                            ),
                            child: Row(
                              children: [
                                _RecentLeadingIcon(item: item),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.title,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        item.subtitle,
                                        style: const TextStyle(
                                          color: Color(0xFF8E8E93),
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDocumentsMedia() {
    const categories = ['All', 'Photos', 'Documents', 'Audio', 'Other'];
    final filtered = _activeFiles.where((f) {
      if (_mediaFilter == 0) return true;
      if (_mediaFilter == 1) return f.category == 'photo';
      if (_mediaFilter == 2) return f.category == 'document';
      if (_mediaFilter == 3) return f.category == 'audio';
      return f.category == 'other';
    }).toList();

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => setState(() => _activeSection = 0),
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                ),
                const Expanded(
                  child: Text(
                    'Documents & Media',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _pickAndAddFile(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add File'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(categories.length, (i) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _FilterPill(
                      label: categories[i],
                      selected: _mediaFilter == i,
                      onTap: () => setState(() => _mediaFilter = i),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(
                      child: Text(
                        'No files yet. Tap + Add File.',
                        style: TextStyle(color: Color(0xFF8E8E93)),
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.only(bottom: 24),
                      itemCount: filtered.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        mainAxisExtent: 195,
                      ),
                      itemBuilder: (context, index) {
                        final file = filtered[index];
                        final isPdf = file.name.toLowerCase().endsWith('.pdf');
                        return Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0E0E0E),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: const Color(0xFF242424)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Container(
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1A1A1A),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: file.previewBase64 != null
                                      ? Image.memory(
                                          base64Decode(file.previewBase64!),
                                          fit: BoxFit.cover,
                                        )
                                      : Center(
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 12,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  isPdf
                                                      ? Icons.description_outlined
                                                      : Icons.insert_drive_file_outlined,
                                                  color: Colors.black,
                                                  size: 22,
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  isPdf
                                                      ? 'PDF'
                                                      : file.category
                                                          .toUpperCase(),
                                                  style: const TextStyle(
                                                    color: Colors.black,
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          file.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          file.formattedSize,
                                          style: const TextStyle(
                                            color: Color(0xFF8E8E93),
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: Color(0xFF8E8E93),
                                      size: 19,
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        final idx = _files.indexWhere(
                                            (e) => e.id == file.id);
                                        if (idx != -1) {
                                          _files[idx] = _files[idx]
                                              .copyWith(isDeleted: true);
                                        }
                                      });
                                      _saveData();
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecycleBin() {
    final deletedPeople = _deletedPeople;
    final deletedFiles = _deletedFiles;

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => setState(() => _activeSection = 0),
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                ),
                const Expanded(
                  child: Text(
                    'Recycle Bin',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (deletedPeople.isNotEmpty || deletedFiles.isNotEmpty)
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _people.removeWhere((p) => p.isDeleted);
                        _files.removeWhere((f) => f.isDeleted);
                      });
                      _saveData();
                    },
                    child: const Text(
                      'Empty',
                      style: TextStyle(color: Color(0xFFFF453A)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: (deletedPeople.isEmpty && deletedFiles.isEmpty)
                  ? const Center(
                      child: Text(
                        'Recycle Bin is empty.',
                        style: TextStyle(color: Color(0xFF8E8E93)),
                      ),
                    )
                  : ListView(
                      children: [
                        ...deletedPeople.map(
                          (p) => ListTile(
                            leading: const Icon(Icons.person_outline,
                                color: Colors.white),
                            title: Text(p.name,
                                style: const TextStyle(color: Colors.white)),
                            subtitle: const Text('Person',
                                style: TextStyle(color: Color(0xFF8E8E93))),
                            trailing: IconButton(
                              tooltip: 'Restore',
                              icon: const Icon(Icons.restore,
                                  color: Colors.white),
                              onPressed: () {
                                setState(() {
                                  final idx = _people
                                      .indexWhere((e) => e.id == p.id);
                                  if (idx != -1) {
                                    _people[idx] =
                                        _people[idx].copyWith(isDeleted: false);
                                  }
                                });
                                _saveData();
                              },
                            ),
                          ),
                        ),
                        ...deletedFiles.map(
                          (f) => ListTile(
                            leading: const Icon(Icons.insert_drive_file_outlined,
                                color: Colors.white),
                            title: Text(f.name,
                                style: const TextStyle(color: Colors.white)),
                            subtitle: Text('File · ${f.formattedSize}',
                                style:
                                    const TextStyle(color: Color(0xFF8E8E93))),
                            trailing: IconButton(
                              tooltip: 'Restore',
                              icon: const Icon(Icons.restore,
                                  color: Colors.white),
                              onPressed: () {
                                setState(() {
                                  final idx =
                                      _files.indexWhere((e) => e.id == f.id);
                                  if (idx != -1) {
                                    _files[idx] =
                                        _files[idx].copyWith(isDeleted: false);
                                  }
                                });
                                _saveData();
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected ? const Color(0xFF1A1A1A) : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: selected
              ? const BorderSide(color: Color(0xFF2C2C2E))
              : BorderSide.none,
        ),
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          leading: Icon(icon, color: Colors.white, size: 21),
          title: Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
          onTap: onTap,
        ),
      ),
    );
  }
}

class _BottomNavButton extends StatelessWidget {
  const _BottomNavButton({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? Colors.white : const Color(0xFF8E8E93);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(selected ? activeIcon : icon, color: color, size: 22),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardStatCard extends StatelessWidget {
  const _DashboardStatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF0E0E0E),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFF242424)),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A1A),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF8E8E93),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF0E0E0E),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF242424)),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 22),
            const SizedBox(height: 8),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentLeadingIcon extends StatelessWidget {
  const _RecentLeadingIcon({required this.item});

  final _RecentUploadItem item;

  @override
  Widget build(BuildContext context) {
    if (item.kind == 'person' && item.person?.avatarBase64 != null) {
      return CircleAvatar(
        radius: 21,
        backgroundImage: MemoryImage(base64Decode(item.person!.avatarBase64!)),
      );
    }
    if (item.kind == 'photo' && item.file?.previewBase64 != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.memory(
          base64Decode(item.file!.previewBase64!),
          width: 42,
          height: 42,
          fit: BoxFit.cover,
        ),
      );
    }
    IconData icon = Icons.person_outline;
    if (item.kind == 'pdf') icon = Icons.picture_as_pdf_outlined;
    if (item.kind == 'file') icon = Icons.insert_drive_file_outlined;
    if (item.kind == 'note') icon = Icons.description_outlined;
    if (item.kind == 'link') icon = Icons.link;

    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: Colors.white, size: 20),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? Colors.white : const Color(0xFF141414),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? Colors.white : const Color(0xFF242424),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.black : const Color(0xFFD1D1D6),
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _PersonGridCard extends StatelessWidget {
  const _PersonGridCard({
    required this.person,
    required this.onTap,
    required this.onToggleFav,
  });

  final PersonProfile person;
  final VoidCallback onTap;
  final VoidCallback onToggleFav;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFF0E0E0E),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFF242424)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1A1A),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: person.avatarBase64 != null
                        ? Image.memory(
                            base64Decode(person.avatarBase64!),
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity,
                          )
                        : const Center(
                            child: Icon(
                              Icons.person_outline,
                              color: Color(0xFF8E8E93),
                              size: 40,
                            ),
                          ),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: GestureDetector(
                      onTap: onToggleFav,
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: const BoxDecoration(
                          color: Color(0xAA000000),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          person.isFavourite ? Icons.star : Icons.star_border,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              person.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (person.role.isNotEmpty) ...[
              const SizedBox(height: 3),
              Row(
                children: [
                  const Icon(Icons.work_outline,
                      color: Color(0xFF8E8E93), size: 13),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      person.role,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF8E8E93),
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (person.location.isNotEmpty) ...[
              const SizedBox(height: 2),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined,
                      color: Color(0xFF8E8E93), size: 13),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      person.location,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF8E8E93),
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CreateTile extends StatelessWidget {
  const _CreateTile({
    required this.highlighted,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final bool highlighted;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: highlighted ? Colors.white : const Color(0xFF1C1C1E),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: highlighted ? Colors.white : const Color(0xFF2C2C2E),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              color: highlighted ? Colors.black : Colors.white,
              size: 22,
            ),
            const SizedBox(height: 14),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: highlighted ? Colors.black : Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: highlighted
                    ? const Color(0xFF48484A)
                    : const Color(0xFF8E8E93),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateSmallTile extends StatelessWidget {
  const _CreateSmallTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFF1C1C1E),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF2C2C2E)),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 19),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddPersonSheet extends StatefulWidget {
  const _AddPersonSheet({
    required this.onSave,
    this.existing,
  });

  final PersonProfile? existing;
  final void Function(PersonProfile person) onSave;

  @override
  State<_AddPersonSheet> createState() => _AddPersonSheetState();
}

class _AddPersonSheetState extends State<_AddPersonSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _roleController;
  late final TextEditingController _locationController;
  late final TextEditingController _dateController;
  String? _avatarBase64;
  bool _isFavourite = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _roleController = TextEditingController(text: widget.existing?.role ?? '');
    _locationController =
        TextEditingController(text: widget.existing?.location ?? '');
    _dateController =
        TextEditingController(text: widget.existing?.upcomingDate ?? '');
    _avatarBase64 = widget.existing?.avatarBase64;
    _isFavourite = widget.existing?.isFavourite ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _roleController.dispose();
    _locationController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  InputDecoration _dec(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFF6E6E73)),
        filled: true,
        fillColor: const Color(0xFF1A1A1A),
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
      );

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
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.existing == null ? 'Add Person' : 'Edit Person',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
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
                  setState(() => _avatarBase64 = base64Encode(bytes));
                }
              },
              child: CircleAvatar(
                radius: 38,
                backgroundColor: const Color(0xFF242424),
                backgroundImage: _avatarBase64 != null
                    ? MemoryImage(base64Decode(_avatarBase64!))
                    : null,
                child: _avatarBase64 == null
                    ? const Icon(Icons.camera_alt_outlined,
                        color: Colors.white, size: 26)
                    : null,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('person_name_field'),
              controller: _nameController,
              style: const TextStyle(color: Colors.white),
              decoration: _dec('Full name'),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('person_role_field'),
              controller: _roleController,
              style: const TextStyle(color: Colors.white),
              decoration: _dec('Role / Occupation (e.g. Engineer)'),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('person_location_field'),
              controller: _locationController,
              style: const TextStyle(color: Colors.white),
              decoration: _dec('Location (e.g. Mumbai)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _dateController,
              style: const TextStyle(color: Colors.white),
              decoration: _dec('Upcoming date (optional, e.g. 12 May)'),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                key: const Key('save_person_button'),
                onPressed: () {
                  final name = _nameController.text.trim();
                  if (name.isEmpty) return;
                  final person = PersonProfile(
                    id: widget.existing?.id ??
                        DateTime.now().microsecondsSinceEpoch.toString(),
                    name: name,
                    role: _roleController.text.trim(),
                    location: _locationController.text.trim(),
                    isFavourite: _isFavourite,
                    updatedAt: DateTime.now(),
                    upcomingDate: _dateController.text.trim().isNotEmpty
                        ? _dateController.text.trim()
                        : null,
                    avatarBase64: _avatarBase64,
                    customFields: widget.existing?.customFields ?? const [],
                    entries: widget.existing?.entries ?? const [],
                  );
                  widget.onSave(person);
                  Navigator.of(context).pop();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: const Text('Save',
                    style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddInfoSheet extends StatefulWidget {
  const _AddInfoSheet({
    required this.people,
    required this.initialPerson,
    required this.onSave,
    this.prefillLink,
  });

  final List<PersonProfile> people;
  final PersonProfile initialPerson;
  final String? prefillLink;
  final void Function(String personId, PersonInfoEntry entry) onSave;

  @override
  State<_AddInfoSheet> createState() => _AddInfoSheetState();
}

class _AddInfoSheetState extends State<_AddInfoSheet> {
  late String _selectedPersonId;
  late String _type;
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;

  @override
  void initState() {
    super.initState();
    _selectedPersonId = widget.initialPerson.id;
    _type = widget.prefillLink != null ? 'link' : 'note';
    _titleController = TextEditingController();
    _contentController = TextEditingController(text: widget.prefillLink ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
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
            const Text(
              'Add Information',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _selectedPersonId,
              dropdownColor: const Color(0xFF1A1A1A),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFF1A1A1A),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFF2C2C2E)),
                ),
              ),
              items: widget.people
                  .map((p) => DropdownMenuItem(value: p.id, child: Text(p.name)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _selectedPersonId = v);
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _FilterPill(
                  label: 'Note',
                  selected: _type == 'note',
                  onTap: () => setState(() => _type = 'note'),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: 'Link',
                  selected: _type == 'link',
                  onTap: () => setState(() => _type = 'link'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _titleController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Title (optional)',
                hintStyle: const TextStyle(color: Color(0xFF6E6E73)),
                filled: true,
                fillColor: const Color(0xFF1A1A1A),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFF2C2C2E)),
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _contentController,
              maxLines: _type == 'note' ? 3 : 1,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: _type == 'link' ? 'Paste URL' : 'Write note',
                hintStyle: const TextStyle(color: Color(0xFF6E6E73)),
                filled: true,
                fillColor: const Color(0xFF1A1A1A),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFF2C2C2E)),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: () {
                  final content = _contentController.text.trim();
                  if (content.isEmpty) return;
                  widget.onSave(
                    _selectedPersonId,
                    PersonInfoEntry(
                      id: DateTime.now().microsecondsSinceEpoch.toString(),
                      title: _titleController.text.trim(),
                      content: content,
                      type: _type,
                      createdAt: DateTime.now(),
                    ),
                  );
                  Navigator.of(context).pop();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: const Text('Save',
                    style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddCustomFieldSheet extends StatefulWidget {
  const _AddCustomFieldSheet({
    required this.people,
    required this.initialPerson,
    required this.onSave,
  });

  final List<PersonProfile> people;
  final PersonProfile initialPerson;
  final void Function(String personId, CustomFieldEntry field) onSave;

  @override
  State<_AddCustomFieldSheet> createState() => _AddCustomFieldSheetState();
}

class _AddCustomFieldSheetState extends State<_AddCustomFieldSheet> {
  late String _selectedPersonId;
  late final TextEditingController _labelController;
  late final TextEditingController _valueController;

  @override
  void initState() {
    super.initState();
    _selectedPersonId = widget.initialPerson.id;
    _labelController = TextEditingController();
    _valueController = TextEditingController();
  }

  @override
  void dispose() {
    _labelController.dispose();
    _valueController.dispose();
    super.dispose();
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
            const Text(
              'Add Custom Field',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _selectedPersonId,
              dropdownColor: const Color(0xFF1A1A1A),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFF1A1A1A),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFF2C2C2E)),
                ),
              ),
              items: widget.people
                  .map((p) => DropdownMenuItem(value: p.id, child: Text(p.name)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _selectedPersonId = v);
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _labelController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Field name (e.g. Phone, Instagram)',
                hintStyle: const TextStyle(color: Color(0xFF6E6E73)),
                filled: true,
                fillColor: const Color(0xFF1A1A1A),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFF2C2C2E)),
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _valueController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Value',
                hintStyle: const TextStyle(color: Color(0xFF6E6E73)),
                filled: true,
                fillColor: const Color(0xFF1A1A1A),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFF2C2C2E)),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: () {
                  final label = _labelController.text.trim();
                  final value = _valueController.text.trim();
                  if (label.isEmpty || value.isEmpty) return;
                  widget.onSave(
                    _selectedPersonId,
                    CustomFieldEntry(label: label, value: value),
                  );
                  Navigator.of(context).pop();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: const Text('Save',
                    style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PersonDetailScreen extends StatelessWidget {
  const _PersonDetailScreen({
    required this.person,
    required this.files,
    required this.onToggleFavourite,
    required this.onEdit,
    required this.onAddInfo,
    required this.onAddField,
    required this.onAddFile,
    required this.onDelete,
  });

  final PersonProfile person;
  final List<MediaFileItem> files;
  final VoidCallback onToggleFavourite;
  final VoidCallback onEdit;
  final VoidCallback onAddInfo;
  final VoidCallback onAddField;
  final VoidCallback onAddFile;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: Icon(
              person.isFavourite ? Icons.star : Icons.star_border,
              color: Colors.white,
            ),
            onPressed: onToggleFavourite,
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined, color: Colors.white),
            onPressed: onEdit,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Color(0xFFFF453A)),
            onPressed: onDelete,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 36,
                backgroundColor: const Color(0xFF1A1A1A),
                backgroundImage: person.avatarBase64 != null
                    ? MemoryImage(base64Decode(person.avatarBase64!))
                    : null,
                child: person.avatarBase64 == null
                    ? const Icon(Icons.person_outline,
                        color: Colors.white, size: 32)
                    : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      person.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (person.role.isNotEmpty)
                      Text(
                        person.role,
                        style: const TextStyle(
                            color: Color(0xFF8E8E93), fontSize: 14),
                      ),
                    if (person.location.isNotEmpty)
                      Text(
                        person.location,
                        style: const TextStyle(
                            color: Color(0xFF8E8E93), fontSize: 13),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            children: [
              ActionChip(
                label: const Text('Add Info'),
                onPressed: onAddInfo,
                backgroundColor: const Color(0xFF1A1A1A),
                labelStyle: const TextStyle(color: Colors.white),
              ),
              ActionChip(
                label: const Text('Add Field'),
                onPressed: onAddField,
                backgroundColor: const Color(0xFF1A1A1A),
                labelStyle: const TextStyle(color: Colors.white),
              ),
              ActionChip(
                label: const Text('Add File'),
                onPressed: onAddFile,
                backgroundColor: const Color(0xFF1A1A1A),
                labelStyle: const TextStyle(color: Colors.white),
              ),
            ],
          ),
          if (person.customFields.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Text(
              'Fields',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            ...person.customFields.map(
              (f) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(f.label,
                    style:
                        const TextStyle(color: Color(0xFF8E8E93), fontSize: 12)),
                subtitle: Text(f.value,
                    style: const TextStyle(color: Colors.white, fontSize: 15)),
              ),
            ),
          ],
          if (person.entries.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Text(
              'Notes & Links',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            ...person.entries.map(
              (e) => Card(
                color: const Color(0xFF0E0E0E),
                child: ListTile(
                  leading: Icon(
                    e.type == 'link' ? Icons.link : Icons.description_outlined,
                    color: Colors.white,
                  ),
                  title: Text(
                    e.title.isNotEmpty ? e.title : e.content,
                    style: const TextStyle(color: Colors.white),
                  ),
                  subtitle: e.title.isNotEmpty
                      ? Text(e.content,
                          style: const TextStyle(color: Color(0xFF8E8E93)))
                      : null,
                  onTap: e.type == 'link'
                      ? () async {
                          final uri = Uri.tryParse(e.content);
                          if (uri != null) {
                            await launchUrl(uri,
                                mode: LaunchMode.externalApplication);
                          }
                        }
                      : null,
                ),
              ),
            ),
          ],
          if (files.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Text(
              'Files',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            ...files.map(
              (f) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.insert_drive_file_outlined,
                    color: Colors.white),
                title: Text(f.name,
                    style: const TextStyle(color: Colors.white)),
                subtitle: Text(f.formattedSize,
                    style: const TextStyle(color: Color(0xFF8E8E93))),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
