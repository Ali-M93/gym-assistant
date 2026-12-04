import 'package:flutter/material.dart';

import '../models/exercise.dart';
import '../models/plan.dart';
import '../plan_store.dart';
import '../theme.dart';
import 'home_screen.dart';
import 'library_screen.dart';
import 'plan_widgets.dart';

class _EItem {
  Exercise exercise;
  int sets;
  String reps;
  int rest;
  String note;
  _EItem(this.exercise, this.sets, this.reps, this.rest, this.note);
}

class _EDay {
  String title;
  final List<_EItem> items;
  _EDay(this.title, this.items);
}

const _restOptions = [30, 45, 60, 90, 120, 180];

/// محرر الخطة: المستخدم يكتب خطة الكابتن، أو يعدّل خطة موجودة.
class PlanEditorScreen extends StatefulWidget {
  final Plan? initial;

  /// يعدّل الخطة المعتمدة نفسها: نحافظ على تقدمه بيها.
  final bool editingCurrent;
  const PlanEditorScreen(
      {super.key, this.initial, this.editingCurrent = false});

  @override
  State<PlanEditorScreen> createState() => _PlanEditorScreenState();
}

class _PlanEditorScreenState extends State<PlanEditorScreen> {
  late final TextEditingController _name;
  late final List<_EDay> _days;

  @override
  void initState() {
    super.initState();
    final p = widget.initial;
    _name = TextEditingController(
        text: p == null
            ? 'خطة الكابتن'
            : (p.request == null ? p.title : 'خطتي (معدّلة)'));
    _days = p == null
        ? [_EDay('اليوم 1', [])]
        : [
            for (final d in p.days)
              _EDay(d.title, [
                for (final i in d.items)
                  _EItem(i.exercise, i.sets, i.reps, i.restSec, i.note)
              ])
          ];
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Plan _toPlan() => Plan(
        _name.text.trim().isEmpty ? 'خطتي' : _name.text.trim(),
        null,
        [
          for (final d in _days)
            if (d.items.isNotEmpty)
              PlanDay(d.title, '', [
                for (final i in d.items)
                  PlanItem(i.exercise, i.sets, i.reps, i.rest, note: i.note)
              ])
        ],
      );

  Future<void> _save() async {
    final plan = _toPlan();
    if (plan.days.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('ضيف تمرين واحد على الأقل حتى تنحفظ الخطة')));
      return;
    }
    if (!widget.editingCurrent) {
      final had = await PlanStore.load();
      if (!mounted) return;
      if (had != null) {
        final ok = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('تبدّل خطتك؟'),
            content: const Text(
                'عندك خطة هسه. إذا حفظت هاي، الخطة القديمة وتقدمك بيها يروحون.'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(c, false),
                  child: const Text('لا')),
              FilledButton(
                  onPressed: () => Navigator.pop(c, true),
                  child: const Text('إي، بدّلها')),
            ],
          ),
        );
        if (ok != true) return;
      }
    }
    await PlanStore.saveCustom(plan, keepProgress: widget.editingCurrent);
    HomeScreen.tab.value = 0;
    if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  Future<void> _addExercise(_EDay day) async {
    final e = await Navigator.of(context).push<Exercise>(
      MaterialPageRoute(builder: (_) => const LibraryScreen(pickMode: true)),
    );
    if (e == null || !mounted) return;
    final item = _EItem(e, 3, '10–12', 60, '');
    setState(() => day.items.add(item));
    await _editItem(item);
  }

  Future<void> _renameDay(_EDay day) async {
    final ctrl = TextEditingController(text: day.title);
    final name = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('اسم اليوم'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'مثلاً: صدر وترايسبس'),
          onSubmitted: (v) => Navigator.pop(c, v),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(c, ctrl.text),
              child: const Text('حفظ')),
        ],
      ),
    );
    final n = name?.trim() ?? '';
    if (n.isNotEmpty) setState(() => day.title = n);
  }

  Future<void> _editItem(_EItem item) async {
    var sets = item.sets;
    var rest = item.rest;
    final reps = TextEditingController(text: item.reps);
    final note = TextEditingController(text: item.note);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, upd) => AlertDialog(
          title: Text(item.exercise.nameAr,
              style: const TextStyle(fontSize: 17)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('الجولات (السيتات)'),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline),
                      onPressed: sets > 1 ? () => upd(() => sets--) : null,
                    ),
                    Text('$sets',
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w800)),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline),
                      onPressed: sets < 10 ? () => upd(() => sets++) : null,
                    ),
                  ],
                ),
                TextField(
                  controller: reps,
                  decoration: const InputDecoration(
                    labelText: 'التكرار',
                    hintText: 'مثلاً: 12 أو 8–10 أو 30 ثانية',
                  ),
                ),
                const SizedBox(height: 14),
                const Text('الراحة'),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final r in _restOptions)
                      ChoiceChip(
                        label: Text(r >= 120 ? '${r ~/ 60} د' : '$r ث'),
                        selected: rest == r,
                        showCheckmark: false,
                        onSelected: (_) => upd(() => rest = r),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: note,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'ملاحظة (اختياري)',
                    hintText: 'مثلاً: وزن 20 كيلو، دروب سيت بالأخير',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('إلغاء')),
            FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: const Text('تمام')),
          ],
        ),
      ),
    );
    if (ok == true && mounted) {
      setState(() {
        item.sets = sets;
        item.rest = rest;
        item.reps = reps.text.trim().isEmpty ? '10' : reps.text.trim();
        item.note = note.text.trim();
      });
    }
  }

  void _move(List<_EItem> list, int i, int dir) {
    final j = i + dir;
    if (j < 0 || j >= list.length) return;
    setState(() {
      final x = list.removeAt(i);
      list.insert(j, x);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(widget.editingCurrent ? 'عدّل خطتي' : 'اكتب خطتك'),
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
      ),
      body: SpaceBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              TextField(
                controller: _name,
                decoration: InputDecoration(
                  labelText: 'اسم الخطة',
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.08),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'كل يوم تمرين: ضيف تمارينه بالترتيب، واضغط على أي تمرين تعدّل جولاته وتكراره وراحته.',
                style: TextStyle(color: AppColors.muted, fontSize: 13),
              ),
              for (var d = 0; d < _days.length; d++) _dayCard(d),
              const SizedBox(height: 12),
              if (_days.length < 7)
                OutlinedButton.icon(
                  onPressed: () => setState(() =>
                      _days.add(_EDay('اليوم ${_days.length + 1}', []))),
                  icon: const Icon(Icons.add),
                  label: const Text('ضيف يوم'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              const SizedBox(height: 18),
              BigButton(
                label: 'احفظ الخطة',
                icon: Icons.save,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dayCard(int d) {
    final day = _days[d];
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Glass(
        padding: const EdgeInsets.fromLTRB(12, 6, 6, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => _renameDay(day),
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(day.title,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w800)),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.edit,
                            size: 16, color: AppColors.muted),
                      ],
                    ),
                  ),
                ),
                if (_days.length > 1)
                  IconButton(
                    tooltip: 'احذف اليوم',
                    icon: const Icon(Icons.delete_outline,
                        color: AppColors.muted),
                    onPressed: () => setState(() => _days.removeAt(d)),
                  ),
              ],
            ),
            for (var i = 0; i < day.items.length; i++) _itemRow(day, i),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => _addExercise(day),
                icon: const Icon(Icons.add),
                label: const Text('ضيف تمرين'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _itemRow(_EDay day, int i) {
    final it = day.items[i];
    final detail = [
      '${it.sets} × ${it.reps}',
      restLabel(it.rest),
      if (it.note.isNotEmpty) it.note,
    ].join(' • ');
    return InkWell(
      onTap: () => _editItem(it),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${i + 1}. ${it.exercise.nameAr}',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(detail,
                      style: const TextStyle(
                          color: AppColors.muted, fontSize: 13)),
                ],
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.arrow_upward, size: 18),
              onPressed: i > 0 ? () => _move(day.items, i, -1) : null,
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.close, size: 18, color: AppColors.muted),
              onPressed: () => setState(() => day.items.removeAt(i)),
            ),
          ],
        ),
      ),
    );
  }
}
