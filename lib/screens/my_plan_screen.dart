import 'package:flutter/material.dart';

import '../models/exercise.dart';
import '../models/plan.dart';
import '../plan_store.dart';
import '../theme.dart';
import 'home_screen.dart';
import 'plan_editor_screen.dart';
import 'plan_widgets.dart';
import 'plans_screen.dart';

/// تبويب «خطتي»: يوم التمرين الجاي، وباقي أيام الخطة.
class MyPlanTab extends StatefulWidget {
  const MyPlanTab({super.key});

  @override
  State<MyPlanTab> createState() => _MyPlanTabState();
}

class _MyPlanTabState extends State<MyPlanTab> {
  SavedPlan? _saved;
  Plan? _plan;
  bool _loading = true;

  /// التمارين المؤشرة باليوم الحالي (ما تنحفظ، بس للجلسة).
  final Set<int> _checked = {};

  @override
  void initState() {
    super.initState();
    PlanStore.changes.addListener(_reload);
    _reload();
  }

  @override
  void dispose() {
    PlanStore.changes.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    final saved = await PlanStore.load();
    final byId = await ExerciseRepo.byId();
    if (!mounted) return;
    setState(() {
      _saved = saved;
      _plan = saved?.build(byId);
      _checked.clear();
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final saved = _saved;
    final plan = _plan;
    if (saved == null || plan == null) return const _Empty();

    final today = plan.days[saved.nextDay];
    final allDone =
        today.items.isNotEmpty && _checked.length == today.items.length;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('خطتي',
                    style:
                        TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              ),
              PopupMenuButton<String>(
                color: const Color(0xFF1C1530),
                icon: const Icon(Icons.more_vert),
                onSelected: (v) => _menu(v, plan),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('عدّل الخطة')),
                  PopupMenuItem(value: 'change', child: Text('بدّل الخطة')),
                  PopupMenuItem(value: 'clear', child: Text('امسح الخطة')),
                ],
              ),
            ],
          ),
          Text(plan.title,
              style: const TextStyle(color: AppColors.muted)),
          const SizedBox(height: 12),
          _Stats(saved: saved, dayCount: plan.days.length),
          const SizedBox(height: 18),
          DayHeader(day: today, badge: 'تمرينك الجاي'),
          const SizedBox(height: 8),
          for (var i = 0; i < today.items.length; i++) ...[
            PlanItemTile(
              item: today.items[i],
              index: i,
              checked: _checked.contains(i),
              onChecked: (on) =>
                  setState(() => on ? _checked.add(i) : _checked.remove(i)),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 6),
          BigButton(
            label: allDone ? 'خلصت التمرين 💪' : 'خلصت التمرين',
            icon: Icons.check_circle,
            onPressed: () => _finish(saved, plan.days.length, allDone),
          ),
          const SizedBox(height: 26),
          const Text('باقي الأيام',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          for (var d = 0; d < plan.days.length; d++)
            if (d != saved.nextDay) _OtherDay(day: plan.days[d], index: d),
        ],
      ),
    );
  }

  Future<void> _finish(SavedPlan saved, int dayCount, bool allDone) async {
    if (!allDone) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('خلصت؟'),
          content: const Text('بعد اكو تمارين ما مؤشرة. نسجّل اليوم خالص؟'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('لا، أكمل')),
            FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: const Text('إي، خلصت')),
          ],
        ),
      );
      if (ok != true) return;
    }
    await PlanStore.finishDay(saved, dayCount);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('عاشت إيدك! هذا تمرينك رقم ${saved.done + 1} 💪'),
    ));
  }

  Future<void> _menu(String v, Plan plan) async {
    if (v == 'edit') {
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => PlanEditorScreen(initial: plan, editingCurrent: true),
      ));
      return;
    }
    if (v == 'change') {
      HomeScreen.tab.value = 1;
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('تمسح الخطة؟'),
        content: const Text('الخطة وتقدمك بيها راح ينمسحون.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('لا')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('امسح')),
        ],
      ),
    );
    if (ok == true) await PlanStore.clear();
  }
}

class _Stats extends StatelessWidget {
  final SavedPlan saved;
  final int dayCount;
  const _Stats({required this.saved, required this.dayCount});

  @override
  Widget build(BuildContext context) {
    final last = saved.lastDone;
    String lastText = 'بعد ما بديت';
    if (last != null) {
      final days = DateTime.now().difference(last).inDays;
      lastText = days == 0
          ? 'اليوم'
          : days == 1
              ? 'البارحة'
              : 'قبل $days أيام';
    }
    return Row(
      children: [
        Expanded(child: _stat('${saved.done}', 'تمرين خلص')),
        const SizedBox(width: 10),
        Expanded(child: _stat('$dayCount', 'أيام بالأسبوع')),
        const SizedBox(width: 10),
        Expanded(child: _stat(lastText, 'آخر تمرين')),
      ],
    );
  }

  Widget _stat(String big, String small) => Glass(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Column(
          children: [
            Text(big,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.pink)),
            Text(small,
                style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          ],
        ),
      );
}

class _OtherDay extends StatelessWidget {
  final PlanDay day;
  final int index;
  const _OtherDay({required this.day, required this.index});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Glass(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            title: Text(day.title,
                style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text(dayInfo(day),
                style: const TextStyle(color: AppColors.muted, fontSize: 13)),
            childrenPadding: const EdgeInsets.fromLTRB(6, 0, 6, 10),
            children: [
              for (var i = 0; i < day.items.length; i++) ...[
                PlanItemTile(item: day.items[i], index: i),
                const SizedBox(height: 8),
              ],
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () => PlanStore.setNext(index),
                  icon: const Icon(Icons.swap_horiz),
                  label: const Text('خليه تمريني الجاي'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Image.asset('assets/app_icon.png',
                    width: 96, height: 96),
              ),
              const SizedBox(height: 16),
              const Text('ماعندك خطة بعد',
                  style:
                      TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              const Text(
                'سوّي خطة على مقاسك بكم سؤال، أو اختار وحدة جاهزة، أو اكتب خطة الكابتن مالتك.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 22),
              BigButton(
                label: 'سوّي خطتي',
                icon: Icons.auto_awesome,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const BuilderScreen()),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () => HomeScreen.tab.value = 1,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                child: const Text('الخطط الجاهزة'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PlanEditorScreen()),
                ),
                icon: const Icon(Icons.edit_note),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                label: const Text('عندي خطة من الكابتن'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
