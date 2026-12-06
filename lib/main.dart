import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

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
}

class Member {
  final String id;
  final String name;
  final String emoji;
  final Color color;
  String spaceId;
  // space 안에서의 위치 (0.0 ~ 1.0 비율)
  double fx = _rng.nextDouble();
  double fy = _rng.nextDouble();
  Member(this.id, this.name, this.emoji, this.color, this.spaceId);
}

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

  final List<Space> spaces = [
    const Space('home', '집', '🏠', Colors.orange),
    const Space('school', '학교', '🏫', Colors.blue),
    const Space('work', '회사', '🏢', Colors.purple),
    const Space('cafe', '카페', '☕', Colors.brown),
  ];

  final List<Member> members = [
    Member('m1', '아빠', '🐻', Colors.brown, 'work'),
    Member('m2', '엄마', '🐰', Colors.pink, 'home'),
    Member('m3', '나', '🐱', Colors.teal, 'school'),
    Member('m4', '동생', '🐶', Colors.amber, 'home'),
  ];

  Timer? _wanderTimer;

  @override
  void initState() {
    super.initState();
    _wanderTimer = Timer.periodic(const Duration(milliseconds: 1800), (_) {
      if (!mounted) return;
      setState(() {
        for (final m in members) {
          // 매번 모두 움직이지 않고 일부만 조금씩 이동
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

  Future<void> _pickSpace(Member m) async {
    final picked = await showModalBottomSheet<String>(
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
                child: Text('${m.name} ${m.emoji} 어디로 이동할까요?',
                    style: Theme.of(ctx).textTheme.titleMedium),
              ),
              for (final s in spaces)
                ListTile(
                  leading: Text(s.icon, style: const TextStyle(fontSize: 26)),
                  title: Text(s.name),
                  trailing: s.id == m.spaceId ? const Icon(Icons.check) : null,
                  onTap: () => Navigator.pop(ctx, s.id),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked != null && picked != m.spaceId) {
      setState(() {
        m.spaceId = picked;
        m.fx = _rng.nextDouble();
        m.fy = _rng.nextDouble();
      });
    }
  }

  Future<void> _addSpace() async {
    final result = await showDialog<Space>(
      context: context,
      builder: (ctx) => const _AddSpaceDialog(),
    );
    if (result != null) setState(() => spaces.add(result));
  }

  Future<void> _addMember() async {
    final result = await showDialog<Member>(
      context: context,
      builder: (ctx) => _AddMemberDialog(startSpaceId: spaces.first.id),
    );
    if (result != null) setState(() => members.add(result));
  }

  @override
  Widget build(BuildContext context) {
    final rows = (spaces.length / 2).ceil();
    final boardH = rows * cardH + (rows - 1) * gap;

    return Scaffold(
      appBar: AppBar(title: const Text('우리 가족 Space')),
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
                const Text('캐릭터를 눌러서 이동시켜 보세요'),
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
                              child: _SpaceCard(space: spaces[i]),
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
        onTap: () => _pickSpace(m),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: m.color.withValues(alpha: 0.25),
                shape: BoxShape.circle,
                border: Border.all(color: m.color, width: 2),
              ),
              child: Text(m.emoji, style: const TextStyle(fontSize: 22)),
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
  const _SpaceCard({required this.space});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: space.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: space.color.withValues(alpha: 0.5), width: 1.5),
      ),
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
        ],
      ),
    );
  }
}

class _AddSpaceDialog extends StatefulWidget {
  const _AddSpaceDialog();

  @override
  State<_AddSpaceDialog> createState() => _AddSpaceDialogState();
}

class _AddSpaceDialogState extends State<_AddSpaceDialog> {
  final _controller = TextEditingController();
  String _icon = kSpaceIcons.first;
  Color _color = kSpaceColors.first;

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
      Space(DateTime.now().millisecondsSinceEpoch.toString(), name, _icon, _color),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Space 추가'),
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
                          color: c == _color ? Colors.black : Colors.transparent,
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
        FilledButton(onPressed: _submit, child: const Text('추가')),
      ],
    );
  }
}

class _AddMemberDialog extends StatefulWidget {
  final String startSpaceId;
  const _AddMemberDialog({required this.startSpaceId});

  @override
  State<_AddMemberDialog> createState() => _AddMemberDialogState();
}

class _AddMemberDialogState extends State<_AddMemberDialog> {
  final _controller = TextEditingController();
  String _emoji = kAnimals.first;
  Color _color = kMemberColors.first;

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
      Member(
        DateTime.now().millisecondsSinceEpoch.toString(),
        name,
        _emoji,
        _color,
        widget.startSpaceId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('구성원 추가'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _color.withValues(alpha: 0.25),
                  shape: BoxShape.circle,
                  border: Border.all(color: _color, width: 3),
                ),
                child: Text(_emoji, style: const TextStyle(fontSize: 34)),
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
            const Text('캐릭터'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in kAnimals)
                  GestureDetector(
                    onTap: () => setState(() => _emoji = e),
                    child: Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: e == _emoji
                            ? _color.withValues(alpha: 0.25)
                            : Colors.transparent,
                        border: Border.all(
                          color: e == _emoji ? _color : Colors.grey.shade300,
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
                          color: c == _color ? Colors.black : Colors.transparent,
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
        FilledButton(onPressed: _submit, child: const Text('추가')),
      ],
    );
  }
}