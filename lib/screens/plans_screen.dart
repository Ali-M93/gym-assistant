import 'package:flutter/material.dart';

import '../models/exercise.dart';
import '../models/plan.dart';
import '../plan_store.dart';
import '../theme.dart';
import 'home_screen.dart';
import 'plan_editor_screen.dart';
import 'plan_widgets.dart';

/// تبويب «الخطط»: سوّي خطتك، أو اختار وحدة جاهزة.
class PlansTab extends StatelessWidget {
  const PlansTab({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          const Text('الخطط',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const Text('سوّي خطة على مقاسك، أو ابدي بوحدة جاهزة.',
              style: TextStyle(color: AppColors.muted)),
          const SizedBox(height: 14),
          _BuilderCard(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const BuilderScreen()),
            ),
          ),
          const SizedBox(height: 10),
          _CoachCard(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const PlanEditorScreen()),
            ),
          ),
          const SizedBox(height: 20),
          const Text('خطط جاهزة',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          for (final p in presets) ...[
            _PresetCard(p),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _BuilderCard extends StatelessWidget {
  final VoidCallback onTap;
  const _BuilderCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(colors: [
            AppColors.purple.withValues(alpha: 0.85),
            AppColors.pink.withValues(alpha: 0.75),
          ]),
        ),
        child: const Row(
          children: [
            Icon(Icons.auto_awesome, size: 36, color: Colors.white),
            SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('سوّي خطتي',
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Colors.white)),
                  Text('جاوب على كم سؤال وتطلعلك خطة على مقاسك',
                      style: TextStyle(color: Colors.white)),
                ],
              ),
            ),
            Icon(Icons.chevron_left, color: Colors.white),
          ],
        ),
      ),
    );
  }
}

class _CoachCard extends StatelessWidget {
  final VoidCallback onTap;
  const _CoachCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: const Glass(
          child: Row(
            children: [
              Icon(Icons.edit_note, size: 34, color: AppColors.pink),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('عندي خطة من الكابتن',
                        style: TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w800)),
                    Text('اكتب خطتك بنفسك: الأيام، التمارين، الجولات والتكرار.',
                        style: TextStyle(color: AppColors.muted)),
                  ],
                ),
              ),
              Icon(Icons.chevron_left, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _PresetCard extends StatelessWidget {
  final PresetPlan p;
  const _PresetCard(this.p);

  @override
  Widget build(BuildContext context) {
    final r = p.request;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => PlanPreviewScreen(request: r, name: p.name),
        )),
        child: Glass(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.name,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(p.about, style: const TextStyle(color: AppColors.muted)),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 4, children: [
                Tag(levelLabels[r.level]!, color: AppColors.pink),
                Tag('${r.days} أيام'),
                Tag(r.atGym ? 'جم' : 'بيت'),
                Tag(goalLabels[r.goal]!),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// الأسئلة
// ---------------------------------------------------------------------------

class BuilderScreen extends StatefulWidget {
  const BuilderScreen({super.key});

  @override
  State<BuilderScreen> createState() => _BuilderScreenState();
}

class _BuilderScreenState extends State<BuilderScreen> {
  Goal _goal = Goal.fit;
  Level _level = Level.beginner;
  int _days = 3;
  bool _atGym = true;
  final Set<Kit> _kit = {};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('سوّي خطتي'),
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
      ),
      body: SpaceBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              _q('1. شنو هدفك؟'),
              _chips<Goal>(Goal.values, _goal, (v) => goalLabels[v]!,
                  (v) => setState(() => _goal = v)),
              _q('2. شكد صارلك تتمرن؟'),
              _chips<Level>(Level.values, _level, _levelText,
                  (v) => setState(() => _level = v)),
              _q('3. كم يوم تكدر تتمرن بالأسبوع؟'),
              _chips<int>(const [2, 3, 4, 5, 6], _days, (v) => '$v أيام',
                  (v) => setState(() => _days = v)),
              _q('4. وين تتمرن؟'),
              _chips<bool>(const [true, false], _atGym,
                  (v) => v ? 'بالجم' : 'بالبيت',
                  (v) => setState(() => _atGym = v)),
              if (!_atGym) ...[
                _q('5. شنو عندك بالبيت؟'),
                const Text('اختار كل اللي عندك. إذا ماكو شي، نشتغل بوزن جسمك.',
                    style: TextStyle(color: AppColors.muted)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final k in kitLabels.keys)
                      FilterChip(
                        label: Text(kitLabels[k]!),
                        selected: _kit.contains(k),
                        selectedColor:
                            AppColors.purple.withValues(alpha: 0.55),
                        backgroundColor: Colors.white.withValues(alpha: 0.06),
                        onSelected: (on) => setState(
                            () => on ? _kit.add(k) : _kit.remove(k)),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 28),
              BigButton(
                label: 'طلّع خطتي',
                icon: Icons.auto_awesome,
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => PlanPreviewScreen(
                    request: PlanRequest(
                      goal: _goal,
                      level: _level,
                      days: _days,
                      atGym: _atGym,
                      homeKit: {..._kit},
                    ),
                  ),
                )),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _levelText(Level l) => switch (l) {
        Level.beginner => 'مبتدئ (أقل من 6 أشهر)',
        Level.intermediate => 'متوسط (6 أشهر – سنتين)',
        Level.advanced => 'متقدم (أكثر من سنتين)',
      };

  Widget _q(String t) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Text(t,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
      );

  Widget _chips<T>(List<T> values, T current, String Function(T) label,
      ValueChanged<T> onPick) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final v in values)
          ChoiceChip(
            label: Text(label(v)),
            selected: v == current,
            showCheckmark: false,
            selectedColor: AppColors.purple.withValues(alpha: 0.55),
            backgroundColor: Colors.white.withValues(alpha: 0.06),
            side: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
            onSelected: (_) => onPick(v),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// عرض الخطة قبل الاعتماد
// ---------------------------------------------------------------------------

class PlanPreviewScreen extends StatelessWidget {
  final PlanRequest request;
  final String? name;
  const PlanPreviewScreen({super.key, required this.request, this.name});

  Future<void> _adopt(BuildContext context) async {
    final had = await PlanStore.load();
    if (!context.mounted) return;
    if (had != null) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('تبدّل خطتك؟'),
          content: const Text(
              'عندك خطة هسه. إذا اعتمدت هاي، الخطة القديمة وتقدمك بيها يروحون.'),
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
    await PlanStore.save(request);
    HomeScreen.tab.value = 0;
    if (context.mounted) {
      Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(name ?? 'خطتك'),
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
      ),
      body: SpaceBackground(
        child: SafeArea(
          child: FutureBuilder<Map<String, Exercise>>(
            future: ExerciseRepo.byId(),
            builder: (context, snap) {
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final plan = buildPlan(request, snap.data!);
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  Glass(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(request.title,
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text(plan.schedule,
                            style: const TextStyle(color: AppColors.muted)),
                        const SizedBox(height: 4),
                        const Text(
                          'اختار وزن تكدر تكمل بيه كل التكرارات بأداء نظيف، وآخر تكرارين يكونن صعبات. من يصير سهل، زيد الوزن شوية.',
                          style: TextStyle(color: AppColors.muted, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  PlanDaysList(plan: plan),
                  const SizedBox(height: 16),
                  BigButton(
                    label: 'اعتمد هاي الخطة',
                    icon: Icons.check_circle,
                    onPressed: () => _adopt(context),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PlanEditorScreen(initial: plan),
                      ),
                    ),
                    icon: const Icon(Icons.edit),
                    label: const Text('عدّلها قبل ما تعتمدها'),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
