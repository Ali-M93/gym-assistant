import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../models/plan.dart';
import '../theme.dart';
import 'exercise_screen.dart';

String restLabel(int sec) =>
    sec >= 120 ? 'راحة ${sec ~/ 60} دقيقة' : 'راحة $sec ثانية';

/// تمرين واحد بالخطة: صورة، اسم، جولات × تكرار، راحة.
class PlanItemTile extends StatelessWidget {
  final PlanItem item;
  final int index;
  final bool? checked;
  final ValueChanged<bool>? onChecked;

  const PlanItemTile({
    super.key,
    required this.item,
    required this.index,
    this.checked,
    this.onChecked,
  });

  @override
  Widget build(BuildContext context) {
    final e = item.exercise;
    final done = checked ?? false;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        // تمرين الكابتن المكتوب باليد ما عنده صفحة.
        onTap: e.id.startsWith(customPrefix)
            ? null
            : () => Navigator.of(context).push(
                  MaterialPageRoute(
                      builder: (_) => ExerciseScreen(exercise: e)),
                ),
        child: Opacity(
          opacity: done ? 0.55 : 1,
          child: Glass(
            radius: 16,
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 64,
                    height: 64,
                    child: e.images.isEmpty
                        ? const _Ph()
                        : CachedNetworkImage(
                            imageUrl: e.images.first,
                            fit: BoxFit.cover,
                            placeholder: (_, __) => const _Ph(),
                            errorWidget: (_, __, ___) => const _Ph(),
                          ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${index + 1}. ${e.nameAr}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          decoration:
                              done ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Tag('${item.sets} × ${item.reps}',
                              color: AppColors.pink),
                          Tag(restLabel(item.restSec)),
                        ],
                      ),
                      if (item.note.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text('📝 ${item.note}',
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.muted)),
                        ),
                    ],
                  ),
                ),
                if (onChecked != null)
                  Checkbox(
                    value: done,
                    activeColor: AppColors.pink,
                    onChanged: (v) => onChecked!(v ?? false),
                  )
                else
                  const Icon(Icons.chevron_left, color: AppColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Ph extends StatelessWidget {
  const _Ph();

  @override
  Widget build(BuildContext context) => Container(
        color: Colors.white.withValues(alpha: 0.08),
        child: const Icon(Icons.fitness_center, color: AppColors.muted),
      );
}

/// عنوان يوم: اسمه والعضلات اللي يشتغل عليها.
class DayHeader extends StatelessWidget {
  final PlanDay day;
  final String? badge;
  const DayHeader({super.key, required this.day, this.badge});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(day.title,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800)),
              Text(dayInfo(day),
                  style:
                      const TextStyle(fontSize: 13, color: AppColors.muted)),
            ],
          ),
        ),
        if (badge != null) Tag(badge!, color: AppColors.pink),
      ],
    );
  }
}

/// كل أيام الخطة، للعرض قبل الاعتماد.
class PlanDaysList extends StatelessWidget {
  final Plan plan;
  const PlanDaysList({super.key, required this.plan});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final d in plan.days) ...[
          const SizedBox(height: 18),
          DayHeader(day: d),
          const SizedBox(height: 8),
          for (var i = 0; i < d.items.length; i++) ...[
            PlanItemTile(item: d.items[i], index: i),
            const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }
}

/// زر عريض بلون التطبيق.
class BigButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  const BigButton(
      {super.key, required this.label, required this.icon, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.purple,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
