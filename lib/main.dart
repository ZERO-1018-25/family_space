import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _rng = Random();

void main() => runApp(const FamilySpaceApp());

class FamilySpaceApp extends StatelessWidget {
  const FamilySpaceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Family Space',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: const HomePage(),
    );
  }
}

class Space {
  final String id;
  final String name;
  final String icon;
  final Color color;
  const Space(this.id, this.name, this.icon, this.color);

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'icon': icon,
        'color': color.toARGB32(),
      };

  factory Space.fromJson(Map<String, dynamic> j) => Space(
        j['id'] as String,
        j['name'] as String,
        j['icon'] as String,
        Color(j['color'] as int),
      );
}

class Member {
  final String id;
  String name;
  String emoji;
  Color color;
  String spaceId;
  // 프로필 사진 (base64). 없으면 emoji를 표시
  String? photo;
  Uint8List? _bytes;
  String? _bytesSrc;
  // space 안에서의 위치 (0.0 ~ 1.0 비율, 저장하지 않음)
  double fx = _rng.nextDouble();
  double fy = _rng.nextDouble();

  Member(this.id, this.name, this.emoji, this.color, this.spaceId,
      {this.photo});

  Uint8List? get photoBytes {
    final p = photo;
    if (p == null) return null;
    if (_bytesSrc != p) {
      try {
        _bytes = base64Decode(p);
      } catch (_) {
        _bytes = null;
      }
      _bytesSrc = p;
    }
    return _bytes;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'emoji': emoji,
        'color': color.toARGB32(),
        'spaceId': spaceId,
        'photo': photo,
      };

  factory Member.fromJson(Map<String, dynamic> j) => Member(
        j['id'] as String,
        j['name'] as String,
        j['emoji'] as String,
        Color(j['color'] as int),
        j['spaceId'] as String,
        photo: j['photo'] as String?,
      );
}

List<Space> _defaultSpaces() => [
      const Space('home', '집', '🏠', Colors.orange),
      const Space('school', '학교', '🏫', Colors.blue),
      const Space('work', '회사', '🏢', Colors.purple),
      const Space('cafe', '카페', '☕', Colors.brown),
    ];

List<Member> _defaultMembers() => [
      Member('m1', '아빠', '🐻', Colors.brown, 'work'),
      Member('m2', '엄마', '🐰', Colors.pink, 'home'),
      Member('m3', '나', '🐱', Colors.teal, 'school'),
      Member('m4', '동생', '🐶', Colors.amber, 'home'),
    ];

const List<String> kSpaceIcons = [
  '🏠', '🏫', '🏢', '☕', '🏥', '🛒', '💪', '⛪', '🌳', '🍽️', '📚', '✈️',
];

const List<Color> kSpaceColors = [
  Colors.orange,
  Colors.blue,
  Colors.purple,
  Colors.brown,
  Colors.green,
  Colors.red,
  Colors.pink,
  Colors.teal,
];

const List<String> kAnimals = [
  '🐻', '🐰', '🐱', '🐶', '🦊', '🐼', '🐯', '🐸', '🐵', '🐥', '🦁', '🐷',
];

const List<Color> kMemberColors = [
  Colors.brown,
  Colors.pink,
  Colors.teal,
  Colors.amber,
  Colors.blue,
  Colors.purple,
  Colors.green,
  Colors.red,
];

bool _sameColor(Color a, Color b) => a.toARGB32() == b.toARGB32();

/// 원형 아바타: 사진이 있으면 사진, 없으면 이모지
class _Avatar extends StatelessWidget {
  final String emoji;
  final Color color;
  final Uint8List? photo;
  final double size;
  const _Avatar({
    required this.emoji,
    required this.color,
    required this.size,
    this.photo,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.25),
        shape: BoxShape.circle,
        border: Border.all(color: color, width: size >= 60 ? 3 : 2),
      ),
      child: photo != null
          ? Image.memory(
              photo!,
              width: double.infinity,
              height: double.infinity,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) =>
                  Text(emoji, style: TextStyle(fontSize: size * 0.55)),
            )
          : Text(emoji, style: TextStyle(fontSize: size * 0.55)),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const double cardH = 190;
  static const double gap = 12;
  static const double charW = 52;
  static const double charH = 62;
  static const double headerH = 48;

  final List<Space> spaces = _defaultSpaces();
  final List<Member> members = _defaultMembers();

  bool _loaded = false;
  Timer? _wanderTimer;

  @override
  void initState() {
    super.initState();
    _load();
    _wanderTimer = Timer.periodic(const Duration(milliseconds: 1800), (_) {
      if (!mounted || !_loaded) return;
      setState(() {
        for (final m in members) {
          if (_rng.nextDouble() < 0.6) {
            m.fx = (m.fx + (_rng.nextDouble() - 0.5) * 0.5).clamp(0.0, 1.0);
            m.fy = (m.fy + (_rng.nextDouble() - 0.5) * 0.5).clamp(0.0, 1.0);
          }
        }
      });
    });
  }

  @override
  void dispose() {
    _wanderTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final s = prefs.getString('spaces');
      final m = prefs.getString('members');

      if (s != null) {
        final list = (jsonDecode(s) as List)
            .map((e) => Space.fromJson(e as Map<String, dynamic>))
            .toList();
        if (list.isNotEmpty) {
          spaces
            ..clear()
            ..addAll(list);
        }
      }
      if (m != null) {
        final list = (jsonDecode(m) as List)
            .map((e) => Member.fromJson(e as Map<String, dynamic>))
            .toList();
        members
          ..clear()
          ..addAll(list);
      }
      for (final mem in members) {
        if (!spaces.any((sp) => sp.id == mem.spaceId)) {
          mem.spaceId = spaces.first.id;
        }
      }
    } catch (_) {
      // 읽기에 실패하면 기본 데이터로 시작
    }
    if (!mounted) return;
    setState(() => _loaded = true);
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          'spaces', jsonEncode(spaces.map((e) => e.toJson()).toList()));
      await prefs.setString(
          'members', jsonEncode(members.map((e) => e.toJson()).toList()));
    } catch (_) {
      // 저장 실패는 무시 (앱은 계속 동작)
    }
  }

  Future<void> _reset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('초기화'),
        content: const Text('저장된 space와 구성원을 모두 지우고 기본 상태로 되돌릴까요?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('초기화'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() {
      spaces
        ..clear()
        ..addAll(_defaultSpaces());
      members
        ..clear()
        ..addAll(_defaultMembers());
    });
    await _save();
  }

  // ---------- 구성원 ----------

  Future<void> _memberMenu(Member m) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _Avatar(
                      emoji: m.emoji,
                      color: m.color,
                      photo: m.photoBytes,
                      size: 32,
                    ),
                    const SizedBox(width: 8),
                    Text('${m.name} 어디로 이동할까요?',
                        style: Theme.of(ctx).textTheme.titleMedium),
                  ],
                ),
              ),
              for (final s in spaces)
                ListTile(
                  leading: Text(s.icon, style: const TextStyle(fontSize: 26)),
                  title: Text(s.name),
                  trailing: s.id == m.spaceId ? const Icon(Icons.check) : null,
                  onTap: () => Navigator.pop(ctx, 'space:${s.id}'),
                ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.edit),
                title: const Text('구성원 수정'),
                onTap: () => Navigator.pop(ctx, 'edit'),
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('구성원 삭제',
                    style: TextStyle(color: Colors.red)),
                onTap: () => Navigator.pop(ctx, 'delete'),
              ),
            ],
          ),
        ),
      ),
    );
    if (action == null) return;
    if (action.startsWith('space:')) {
      final id = action.substring(6);
      if (id != m.spaceId) {
        setState(() {
          m.spaceId = id;
          m.fx = _rng.nextDouble();
          m.fy = _rng.nextDouble();
        });
        _save();
      }
    } else if (action == 'edit') {
      await _editMember(m);
    } else if (action == 'delete') {
      await _deleteMember(m);
    }
  }

  Future<void> _addMember() async {
    final result = await showDialog<Member>(
      context: context,
      builder: (ctx) => _MemberDialog(startSpaceId: spaces.first.id),
    );
    if (result != null) {
      setState(() => members.add(result));
      _save();
    }
  }

  Future<void> _editMember(Member m) async {
    final result = await showDialog<Member>(
      context: context,
      builder: (ctx) => _MemberDialog(initial: m, startSpaceId: m.spaceId),
    );
    if (result == null) return;
    setState(() {
      m.name = result.name;
      m.emoji = result.emoji;
      m.color = result.color;
      m.photo = result.photo;
    });
    _save();
  }

  Future<void> _deleteMember(Member m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${m.name} 삭제'),
        content: const Text('이 구성원을 삭제할까요?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => members.removeWhere((x) => x.id == m.id));
    _save();
  }

  // ---------- Space ----------

  Future<void> _addSpace() async {
    final result = await showDialog<Space>(
      context: context,
      builder: (ctx) => const _SpaceDialog(),
    );
    if (result != null) {
      setState(() => spaces.add(result));
      _save();
    }
  }

  Future<void> _spaceMenu(Space space) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text('${space.icon} ${space.name}',
                  style: Theme.of(ctx).textTheme.titleMedium),
            ),
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('수정'),
              onTap: () => Navigator.pop(ctx, 'edit'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text('삭제', style: TextStyle(color: Colors.red)),
              onTap: () => Navigator.pop(ctx, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (action == 'edit') {
      await _editSpace(space);
    } else if (action == 'delete') {
      await _deleteSpace(space);
    }
  }

  Future<void> _editSpace(Space space) async {
    final result = await showDialog<Space>(
      context: context,
      builder: (ctx) => _SpaceDialog(initial: space),
    );
    if (result == null) return;
    final i = spaces.indexWhere((s) => s.id == space.id);
    if (i < 0) return;
    setState(() => spaces[i] = result);
    _save();
  }

  Future<void> _deleteSpace(Space space) async {
    if (spaces.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('마지막 space는 삭제할 수 없어요')),
      );
      return;
    }
    final count = members.where((m) => m.spaceId == space.id).length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${space.name} 삭제'),
        content: Text(count > 0
            ? '이 space에 있는 구성원 $count명은 다른 space로 이동해요. 삭제할까요?'
            : '삭제할까요?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() {
      spaces.removeWhere((s) => s.id == space.id);
      for (final m in members) {
        if (m.spaceId == space.id) {
          m.spaceId = spaces.first.id;
          m.fx = _rng.nextDouble();
          m.fy = _rng.nextDouble();
        }
      }
    });
    _save();
  }

  // ---------- 화면 ----------

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final rows = (spaces.length / 2).ceil();
    final boardH = rows * cardH + (rows - 1) * gap;

    return Scaffold(
      appBar: AppBar(
        title: const Text('우리 가족 Space'),
        actions: [
          IconButton(
            tooltip: '초기화',
            icon: const Icon(Icons.restart_alt),
            onPressed: _reset,
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          FloatingActionButton.extended(
            heroTag: 'addMember',
            onPressed: _addMember,
            icon: const Icon(Icons.person_add),
            label: const Text('구성원 추가'),
          ),
          const SizedBox(height: 12),
          FloatingActionButton.extended(
            heroTag: 'addSpace',
            onPressed: _addSpace,
            icon: const Icon(Icons.add_location_alt),
            label: const Text('Space 추가'),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 160),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('캐릭터를 누르면 이동/수정/삭제, space의 ⋮ 버튼으로 수정/삭제'),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final cardW = (constraints.maxWidth - gap) / 2;
                    return SizedBox(
                      height: boardH,
                      child: Stack(
                        children: [
                          for (var i = 0; i < spaces.length; i++)
                            Positioned(
                              left: (i % 2) * (cardW + gap),
                              top: (i ~/ 2) * (cardH + gap),
                              width: cardW,
                              height: cardH,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onLongPress: () => _spaceMenu(spaces[i]),
                                onSecondaryTap: () => _spaceMenu(spaces[i]),
                                child: _SpaceCard(
                                  space: spaces[i],
                                  onMenu: () => _spaceMenu(spaces[i]),
                                ),
                              ),
                            ),
                          for (final m in members) _buildMember(m, cardW),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMember(Member m, double cardW) {
    final idx = spaces.indexWhere((s) => s.id == m.spaceId);
    final roamW = max(0.0, cardW - 16 - charW);
    final roamH = max(0.0, cardH - headerH - charH - 6);

    final left = (idx % 2) * (cardW + gap) + 8 + m.fx * roamW;
    final top = (idx ~/ 2) * (cardH + gap) + headerH + m.fy * roamH;

    return AnimatedPositioned(
      key: ValueKey(m.id),
      duration: const Duration(milliseconds: 1500),
      curve: Curves.easeInOut,
      left: left,
      top: top,
      width: charW,
      height: charH,
      child: GestureDetector(
        onTap: () => _memberMenu(m),
        child: Column(
          children: [
            _Avatar(
              emoji: m.emoji,
              color: m.color,
              photo: m.photoBytes,
              size: 40,
            ),
            const SizedBox(height: 2),
            Text(m.name,
                style: const TextStyle(fontSize: 11),
                overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}

class _SpaceCard extends StatelessWidget {
  final Space space;
  final VoidCallback onMenu;
  const _SpaceCard({required this.space, required this.onMenu});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 12),
      decoration: BoxDecoration(
        color: space.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: space.color.withValues(alpha: 0.5), width: 1.5),
      ),
      child: Align(
        alignment: Alignment.topLeft,
        child: Row(
          children: [
            Text(space.icon, style: const TextStyle(fontSize: 22)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                space.name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            IconButton(
              tooltip: '수정/삭제',
              icon: const Icon(Icons.more_vert, size: 20),
              visualDensity: VisualDensity.compact,
              onPressed: onMenu,
            ),
          ],
        ),
      ),
    );
  }
}

/// Space 추가/수정 공용 다이얼로그 (initial이 있으면 수정)
class _SpaceDialog extends StatefulWidget {
  final Space? initial;
  const _SpaceDialog({this.initial});

  @override
  State<_SpaceDialog> createState() => _SpaceDialogState();
}

class _SpaceDialogState extends State<_SpaceDialog> {
  late final TextEditingController _controller;
  late String _icon;
  late Color _color;

  bool get _isEdit => widget.initial != null;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial?.name ?? '');
    _icon = widget.initial?.icon ?? kSpaceIcons.first;
    _color = widget.initial?.color ?? kSpaceColors.first;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isEmpty) return;
    Navigator.pop(
      context,
      Space(
        widget.initial?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        name,
        _icon,
        _color,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEdit ? 'Space 수정' : 'Space 추가'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              maxLength: 10,
              decoration: const InputDecoration(labelText: '이름 (예: 할머니 댁)'),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 8),
            const Text('아이콘'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in kSpaceIcons)
                  GestureDetector(
                    onTap: () => setState(() => _icon = e),
                    child: Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: e == _icon
                            ? _color.withValues(alpha: 0.25)
                            : Colors.transparent,
                        border: Border.all(
                          color: e == _icon ? _color : Colors.grey.shade300,
                          width: 2,
                        ),
                      ),
                      child: Text(e, style: const TextStyle(fontSize: 20)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            const Text('색상'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in kSpaceColors)
                  GestureDetector(
                    onTap: () => setState(() => _color = c),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _sameColor(c, _color)
                              ? Colors.black
                              : Colors.transparent,
                          width: 3,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('취소'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(_isEdit ? '저장' : '추가'),
        ),
      ],
    );
  }
}

/// 구성원 추가/수정 공용 다이얼로그 (initial이 있으면 수정)
class _MemberDialog extends StatefulWidget {
  final Member? initial;
  final String startSpaceId;
  const _MemberDialog({this.initial, required this.startSpaceId});

  @override
  State<_MemberDialog> createState() => _MemberDialogState();
}

class _MemberDialogState extends State<_MemberDialog> {
  late final TextEditingController _controller;
  late String _emoji;
  late Color _color;
  String? _photo;

  bool get _isEdit => widget.initial != null;

  Uint8List? get _photoBytes {
    final p = _photo;
    if (p == null) return null;
    try {
      return base64Decode(p);
    } catch (_) {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial?.name ?? '');
    _emoji = widget.initial?.emoji ?? kAnimals.first;
    _color = widget.initial?.color ?? kMemberColors.first;
    _photo = widget.initial?.photo;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final x = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 256,
        maxHeight: 256,
        imageQuality: 80,
      );
      if (x == null) return;
      final bytes = await x.readAsBytes();
      if (!mounted) return;
      setState(() => _photo = base64Encode(bytes));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('사진을 불러오지 못했어요')),
      );
    }
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isEmpty) return;
    Navigator.pop(
      context,
      Member(
        widget.initial?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        name,
        _emoji,
        _color,
        widget.startSpaceId,
        photo: _photo,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEdit ? '구성원 수정' : '구성원 추가'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: _Avatar(
                emoji: _emoji,
                color: _color,
                photo: _photoBytes,
                size: 72,
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _pickPhoto,
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: const Text('사진 선택'),
                  ),
                  if (_photo != null)
                    TextButton(
                      onPressed: () => setState(() => _photo = null),
                      child: const Text('사진 삭제'),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _controller,
              autofocus: true,
              maxLength: 6,
              decoration: const InputDecoration(labelText: '이름 (예: 할머니)'),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 8),
            const Text('캐릭터 (사진 대신 사용)'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in kAnimals)
                  GestureDetector(
                    onTap: () => setState(() {
                      _emoji = e;
                      _photo = null;
                    }),
                    child: Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: (_photo == null && e == _emoji)
                            ? _color.withValues(alpha: 0.25)
                            : Colors.transparent,
                        border: Border.all(
                          color: (_photo == null && e == _emoji)
                              ? _color
                              : Colors.grey.shade300,
                          width: 2,
                        ),
                      ),
                      child: Text(e, style: const TextStyle(fontSize: 20)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            const Text('테두리 색상'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in kMemberColors)
                  GestureDetector(
                    onTap: () => setState(() => _color = c),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _sameColor(c, _color)
                              ? Colors.black
                              : Colors.transparent,
                          width: 3,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('취소'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(_isEdit ? '저장' : '추가'),
        ),
      ],
    );
  }
}