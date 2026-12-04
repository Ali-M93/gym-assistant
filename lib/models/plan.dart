import 'dart:math';

import 'exercise.dart';

/// الهدف من التمرين.
enum Goal { bulk, cut, fit }

/// مستوى المتدرب.
enum Level { beginner, intermediate, advanced }

/// الأدوات. وزن الجسم متوفر دائماً فما يحتاج عنصر.
enum Kit { gym, dumbbell, band, bar }

const goalLabels = {
  Goal.bulk: 'تضخيم وقوة',
  Goal.cut: 'تنشيف وحرق دهون',
  Goal.fit: 'لياقة عامة',
};

const levelLabels = {
  Level.beginner: 'مبتدئ',
  Level.intermediate: 'متوسط',
  Level.advanced: 'متقدم',
};

const kitLabels = {
  Kit.dumbbell: 'دمبلات',
  Kit.band: 'مطاط مقاومة (باند)',
  Kit.bar: 'عقلة (بار سحب)',
};

/// أجوبة الأسئلة. الخطة تنحسب منها دائماً، فنحفظ الأجوبة بس.
class PlanRequest {
  final Goal goal;
  final Level level;
  final int days; // 2..6
  final bool atGym;
  final Set<Kit> homeKit;

  const PlanRequest({
    required this.goal,
    required this.level,
    required this.days,
    required this.atGym,
    this.homeKit = const {},
  });

  Set<Kit> get kit =>
      atGym ? {Kit.gym, Kit.dumbbell, Kit.band, Kit.bar} : homeKit;

  String get title =>
      '${goalLabels[goal]} • ${levelLabels[level]} • $days أيام • ${atGym ? 'جم' : 'بيت'}';

  Map<String, dynamic> toJson() => {
        'goal': goal.name,
        'level': level.name,
        'days': days,
        'atGym': atGym,
        'homeKit': [for (final k in homeKit) k.name],
      };

  factory PlanRequest.fromJson(Map<String, dynamic> j) => PlanRequest(
        goal: Goal.values.byName(j['goal'] as String),
        level: Level.values.byName(j['level'] as String),
        days: (j['days'] as num).toInt().clamp(2, 6),
        atGym: j['atGym'] as bool,
        homeKit: {
          for (final k in (j['homeKit'] as List? ?? const []))
            Kit.values.byName(k as String)
        },
      );
}

class PlanItem {
  final Exercise exercise;
  final int sets;
  final String reps;
  final int restSec;
  final String note; // ملاحظة الكابتن: الوزن، دروب سيت…
  const PlanItem(this.exercise, this.sets, this.reps, this.restSec,
      {this.note = ''});
}

/// سطر صغير تحت اسم اليوم: العضلات (إذا معروفة) وعدد التمارين.
String dayInfo(PlanDay d) => [
      if (d.focus.isNotEmpty) d.focus,
      '${d.items.length} تمارين',
    ].join(' • ');

class PlanDay {
  final String title;
  final String focus;
  final List<PlanItem> items;
  const PlanDay(this.title, this.focus, this.items);
}

class Plan {
  final String title;
  final PlanRequest? request; // null = خطة كتبها المستخدم (مثلاً من الكابتن)
  final List<PlanDay> days;
  const Plan(this.title, this.request, this.days);

  String get schedule => _schedules[days.length] ?? '';
}

// ---------------------------------------------------------------------------
// الخطة الخاصة (اللي يكتبها المستخدم بنفسه)
// ---------------------------------------------------------------------------

const customPrefix = 'custom:';

/// تمرين مو موجود بالمكتبة: اسم بس.
Exercise customExercise(String name) => Exercise(
      id: '$customPrefix$name',
      nameAr: name,
      nameEn: '',
      primary: const [],
      secondary: const [],
      stepsAr: const [],
      stepsEn: const [],
      images: const [],
    );

Map<String, dynamic> planToJson(Plan p) => {
      'title': p.title,
      'days': [
        for (final d in p.days)
          {
            'title': d.title,
            'items': [
              for (final i in d.items)
                {
                  'id': i.exercise.id,
                  'sets': i.sets,
                  'reps': i.reps,
                  'rest': i.restSec,
                  if (i.note.isNotEmpty) 'note': i.note,
                }
            ],
          }
      ],
    };

Plan planFromJson(Map<String, dynamic> j, Map<String, Exercise> byId) {
  final days = <PlanDay>[];
  for (final d in (j['days'] as List? ?? const [])) {
    final m = d as Map<String, dynamic>;
    final items = <PlanItem>[];
    for (final it in (m['items'] as List? ?? const [])) {
      final x = it as Map<String, dynamic>;
      final id = x['id'] as String;
      final e = byId[id] ??
          customExercise(id.startsWith(customPrefix)
              ? id.substring(customPrefix.length)
              : id);
      items.add(PlanItem(
        e,
        (x['sets'] as num?)?.toInt() ?? 3,
        x['reps'] as String? ?? '10',
        (x['rest'] as num?)?.toInt() ?? 60,
        note: x['note'] as String? ?? '',
      ));
    }
    days.add(PlanDay(m['title'] as String? ?? 'يوم ${days.length + 1}', '',
        items));
  }
  return Plan(j['title'] as String? ?? 'خطتي', null, days);
}

const _schedules = {
  2: 'مثلاً: السبت والثلاثاء',
  3: 'مثلاً: السبت، الاثنين، الأربعاء',
  4: 'مثلاً: السبت، الأحد، الثلاثاء، الأربعاء',
  5: 'مثلاً: من السبت للأربعاء، والخميس والجمعة راحة',
  6: 'مثلاً: من السبت للخميس، والجمعة راحة',
};

/// خطط جاهزة: كل وحدة مجرد أجوبة جاهزة لنفس المحرك.
class PresetPlan {
  final String name;
  final String about;
  final PlanRequest request;
  const PresetPlan(this.name, this.about, this.request);
}

const presets = [
  PresetPlan(
    'البداية بالجم',
    'جسم كامل 3 أيام بالأسبوع. أحسن بداية لأي واحد جديد على الحديد.',
    PlanRequest(
        goal: Goal.fit, level: Level.beginner, days: 3, atGym: true),
  ),
  PresetPlan(
    'البداية بالبيت بدون أدوات',
    'جسم كامل 3 أيام بوزن جسمك بس. ما تحتاج ولا شي.',
    PlanRequest(
        goal: Goal.fit, level: Level.beginner, days: 3, atGym: false),
  ),
  PresetPlan(
    'البيت بالدمبلات',
    'علوي وسفلي 4 أيام بزوج دمبلات ووزن الجسم.',
    PlanRequest(
        goal: Goal.bulk,
        level: Level.intermediate,
        days: 4,
        atGym: false,
        homeKit: {Kit.dumbbell}),
  ),
  PresetPlan(
    'تضخيم: علوي وسفلي',
    '4 أيام بالجم، كل عضلة مرتين بالأسبوع.',
    PlanRequest(
        goal: Goal.bulk, level: Level.intermediate, days: 4, atGym: true),
  ),
  PresetPlan(
    'تنشيف 5 أيام',
    'تكرارات أعلى وراحة أقل، وبآخر كل يوم تمرين حرق.',
    PlanRequest(
        goal: Goal.cut, level: Level.intermediate, days: 5, atGym: true),
  ),
  PresetPlan(
    'دفع، سحب، أرجل',
    '6 أيام للمتقدمين، كل عضلة مرتين بالأسبوع وبحجم عالي.',
    PlanRequest(
        goal: Goal.bulk, level: Level.advanced, days: 6, atGym: true),
  ),
];

// ---------------------------------------------------------------------------
// المحرك
// ---------------------------------------------------------------------------

/// بديل لتمرين: أول بديل تتوفر أدواته ينختار.
class _C {
  final String id;
  final Set<Kit> needs;
  const _C(this.id, [this.needs = const {}]);
}

class _Slot {
  final bool compound;
  final bool timed;
  final List<_C> options;
  const _Slot(this.options, {this.compound = false, this.timed = false});
}

const _g = {Kit.gym};
const _d = {Kit.dumbbell};
const _b = {Kit.band};
const _bar = {Kit.bar};

const _slots = <String, _Slot>{
  'squat': _Slot([
    _C('Barbell_Squat', _g),
    _C('Dumbbell_Squat', _d),
    _C('Squats_-_With_Bands', _b),
    _C('Bodyweight_Squat'),
  ], compound: true),
  'legpress': _Slot([
    _C('Leg_Press', _g),
    _C('Split_Squat_with_Dumbbells', _d),
    _C('Split_Squats'),
  ], compound: true),
  'lunge': _Slot([
    _C('Dumbbell_Lunges', _d),
    _C('Bodyweight_Walking_Lunge'),
  ], compound: true),
  'hinge': _Slot([
    _C('Romanian_Deadlift', _g),
    _C('Stiff-Legged_Dumbbell_Deadlift', _d),
    _C('Band_Good_Morning_Pull_Through', _b),
    _C('Single_Leg_Glute_Bridge'),
  ], compound: true),
  'hamcurl': _Slot([
    _C('Lying_Leg_Curls', _g),
    _C('Seated_Band_Hamstring_Curl', _b),
    _C('Butt_Lift_Bridge'),
  ]),
  'legext': _Slot([
    _C('Leg_Extensions', _g),
    _C('Dumbbell_Rear_Lunge', _d),
    _C('Split_Squats'),
  ]),
  'calf': _Slot([
    _C('Standing_Calf_Raises', _g),
    _C('Standing_Dumbbell_Calf_Raise', _d),
    _C('Calf_Raises_-_With_Bands', _b),
  ]),
  'hpush': _Slot([
    _C('Barbell_Bench_Press_-_Medium_Grip', _g),
    _C('Dumbbell_Bench_Press', _d),
    _C('Bench_Press_-_With_Bands', _b),
    _C('Pushups'),
  ], compound: true),
  'incline': _Slot([
    _C('Incline_Dumbbell_Press', _d),
    _C('Push-Ups_With_Feet_Elevated'),
  ], compound: true),
  'fly': _Slot([
    _C('Cable_Crossover', _g),
    _C('Dumbbell_Flyes', _d),
    _C('Cross_Over_-_With_Bands', _b),
    _C('Push-Up_Wide'),
  ]),
  'vpush': _Slot([
    _C('Standing_Military_Press', _g),
    _C('Seated_Dumbbell_Press', _d),
    _C('Shoulder_Press_-_With_Bands', _b),
    _C('Decline_Push-Up'),
  ], compound: true),
  'lateral': _Slot([
    _C('Side_Lateral_Raise', _d),
    _C('Lateral_Raise_-_With_Bands', _b),
  ]),
  'vpull': _Slot([
    _C('Wide-Grip_Lat_Pulldown', _g),
    _C('Band_Assisted_Pull-Up', {Kit.bar, Kit.band}),
    _C('Chin-Up', _bar),
    _C('Inverted_Row'),
  ], compound: true),
  'hpull': _Slot([
    _C('Seated_Cable_Rows', _g),
    _C('One-Arm_Dumbbell_Row', _d),
    _C('Inverted_Row'),
  ], compound: true),
  'rear': _Slot([
    _C('Face_Pull', _g),
    _C('Reverse_Flyes', _d),
    _C('Band_Pull_Apart', _b),
  ]),
  'biceps': _Slot([
    _C('Barbell_Curl', _g),
    _C('Dumbbell_Bicep_Curl', _d),
    _C('Chin-Up', _bar),
  ]),
  'hammer': _Slot([
    _C('Hammer_Curls', _d),
  ]),
  'triceps': _Slot([
    _C('Triceps_Pushdown_-_Rope_Attachment', _g),
    _C('Standing_Dumbbell_Triceps_Extension', _d),
    _C('Band_Skull_Crusher', _b),
    _C('Bench_Dips'),
  ]),
  'abs': _Slot([
    _C('Cable_Crunch', _g),
    _C('Crunches'),
  ]),
  'plank': _Slot([_C('Plank')], timed: true),
  'twist': _Slot([_C('Air_Bike')]),
  'burn': _Slot([_C('Mountain_Climbers')], timed: true),
};

typedef _Tpl = (String title, String focus, List<String> slots);

const _fullA = ('جسم كامل أ', 'أرجل، صدر، ظهر',
    ['squat', 'hpush', 'hpull', 'hinge', 'lateral', 'plank']);
const _fullB = ('جسم كامل ب', 'أرجل، أكتاف، ظهر، ذراع',
    ['lunge', 'vpush', 'vpull', 'hamcurl', 'biceps', 'triceps', 'abs']);
const _fullC = ('جسم كامل ج', 'أرجل، صدر علوي، ظهر',
    ['legpress', 'incline', 'hpull', 'calf', 'rear', 'plank']);
const _upperA = ('علوي أ', 'صدر، ظهر، أكتاف، ذراع',
    ['hpush', 'hpull', 'vpush', 'vpull', 'biceps', 'triceps']);
const _lowerA = ('سفلي أ', 'فخذ أمامي، خلفي، سمانة، بطن',
    ['squat', 'hamcurl', 'lunge', 'calf', 'plank']);
const _upperB = ('علوي ب', 'صدر علوي، ظهر، أكتاف',
    ['incline', 'vpull', 'lateral', 'hpull', 'fly', 'rear', 'abs']);
const _lowerB = ('سفلي ب', 'خلفي، أرداف، فخذ أمامي، بطن',
    ['hinge', 'legpress', 'legext', 'calf', 'twist']);
const _push = ('دفع', 'صدر، أكتاف، ترايسبس',
    ['hpush', 'vpush', 'incline', 'lateral', 'fly', 'triceps']);
const _pull = ('سحب', 'ظهر، كتف خلفي، بايسبس',
    ['vpull', 'hpull', 'rear', 'biceps', 'hammer', 'abs']);
const _legs = ('أرجل', 'فخذ، أرداف، سمانة، بطن',
    ['squat', 'hinge', 'legpress', 'legext', 'hamcurl', 'calf', 'plank']);

List<_Tpl> _split(PlanRequest r) {
  switch (r.days) {
    case 2:
      return [_fullA, _fullB];
    case 3:
      return r.level == Level.beginner
          ? [_fullA, _fullB, _fullC]
          : [_push, _pull, _legs];
    case 4:
      return [_upperA, _lowerA, _upperB, _lowerB];
    case 5:
      return [_upperA, _lowerA, _push, _pull, _legs];
    default:
      return [_push, _pull, _legs, _push, _pull, _legs];
  }
}

_C? _pick(_Slot s, Set<Kit> kit, Map<String, Exercise> byId) {
  for (final c in s.options) {
    if (kit.containsAll(c.needs) && byId.containsKey(c.id)) return c;
  }
  return null;
}

PlanItem _dose(_Slot s, _C c, PlanRequest r, Exercise e) {
  if (s.timed) {
    final t = switch (r.level) {
      Level.beginner => '20–30 ثانية',
      Level.intermediate => '30–45 ثانية',
      Level.advanced => '45–60 ثانية',
    };
    return PlanItem(e, 3, t, 45);
  }
  int sets;
  String reps;
  int rest;
  switch (r.goal) {
    case Goal.bulk:
      sets = s.compound ? 4 : 3;
      reps = s.compound ? '6–10' : '10–12';
      rest = s.compound ? 120 : 75;
    case Goal.cut:
      sets = 3;
      reps = s.compound ? '10–12' : '12–15';
      rest = s.compound ? 60 : 45;
    case Goal.fit:
      sets = 3;
      reps = s.compound ? '8–12' : '12–15';
      rest = s.compound ? 90 : 60;
  }
  if (r.level == Level.beginner) sets = max(2, sets - 1);
  if (r.level == Level.advanced && s.compound) sets += 1;
  // بوزن الجسم الوزن ما يزيد، فنزيد التكرار.
  if (c.needs.isEmpty) reps = r.level == Level.beginner ? '8–15' : '12–20';
  return PlanItem(e, sets, reps, rest);
}

Plan buildPlan(PlanRequest r, Map<String, Exercise> byId) {
  final kit = r.kit;
  final days = <PlanDay>[];
  final split = _split(r);
  final counts = <String, int>{};
  for (final t in split) {
    counts[t.$1] = (counts[t.$1] ?? 0) + 1;
  }
  final seen = <String, int>{};
  for (final (title, focus, slots) in split) {
    final used = <String>{};
    final items = <PlanItem>[];
    final all = [...slots, if (r.goal == Goal.cut) 'burn'];
    for (final key in all) {
      final s = _slots[key];
      if (s == null) continue;
      final c = _pick(s, kit, byId);
      if (c == null || !used.add(c.id)) continue;
      items.add(_dose(s, c, r, byId[c.id]!));
    }
    var name = title;
    if ((counts[title] ?? 0) > 1) {
      final n = (seen[title] ?? 0) + 1;
      seen[title] = n;
      name = '$title $n';
    }
    days.add(PlanDay(name, focus, items));
  }
  return Plan(r.title, r, days);
}
