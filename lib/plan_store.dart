import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/exercise.dart';
import 'models/plan.dart';

/// الخطة المعتمدة وتقدم المستخدم بيها.
/// يا أجوبة (`request`) والخطة تنحسب منها، يا خطة مكتوبة (`custom`).
class SavedPlan {
  final PlanRequest? request;
  final Map<String, dynamic>? custom;
  final int nextDay; // رقم اليوم الجاي بالخطة (من 0)
  final int done; // كم يوم تمرين خلص
  final DateTime? lastDone;
  const SavedPlan(
      this.request, this.custom, this.nextDay, this.done, this.lastDone);

  Plan build(Map<String, Exercise> byId) => request != null
      ? buildPlan(request!, byId)
      : planFromJson(custom!, byId);
}

class PlanStore {
  static const _kReq = 'plan_request';
  static const _kCustom = 'plan_custom';
  static const _kNext = 'plan_next_day';
  static const _kDone = 'plan_done';
  static const _kLast = 'plan_last_done';

  /// تتغير كل ما تنحفظ خطة أو يخلص يوم، حتى الشاشات تتحدث.
  static final changes = ValueNotifier<int>(0);

  static Future<SavedPlan?> load() async {
    final p = await SharedPreferences.getInstance();
    try {
      PlanRequest? req;
      Map<String, dynamic>? custom;
      int count;
      final c = p.getString(_kCustom);
      final r = p.getString(_kReq);
      if (c != null) {
        custom = jsonDecode(c) as Map<String, dynamic>;
        count = (custom['days'] as List).length;
      } else if (r != null) {
        req = PlanRequest.fromJson(jsonDecode(r) as Map<String, dynamic>);
        count = req.days;
      } else {
        return null;
      }
      if (count == 0) return null;
      final last = p.getString(_kLast);
      return SavedPlan(
        req,
        custom,
        (p.getInt(_kNext) ?? 0) % count,
        p.getInt(_kDone) ?? 0,
        last == null ? null : DateTime.tryParse(last),
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> _resetProgress(SharedPreferences p) async {
    await p.setInt(_kNext, 0);
    await p.setInt(_kDone, 0);
    await p.remove(_kLast);
  }

  static Future<void> save(PlanRequest r) async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_kCustom);
    await p.setString(_kReq, jsonEncode(r.toJson()));
    await _resetProgress(p);
    changes.value++;
  }

  /// يحفظ خطة مكتوبة. `keepProgress` لما المستخدم يعدّل خطته الحالية.
  static Future<void> saveCustom(Plan plan, {bool keepProgress = false}) async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_kReq);
    await p.setString(_kCustom, jsonEncode(planToJson(plan)));
    if (keepProgress) {
      await p.setInt(_kNext, (p.getInt(_kNext) ?? 0) % plan.days.length);
    } else {
      await _resetProgress(p);
    }
    changes.value++;
  }

  static Future<void> clear() async {
    final p = await SharedPreferences.getInstance();
    for (final k in [_kReq, _kCustom, _kNext, _kDone, _kLast]) {
      await p.remove(k);
    }
    changes.value++;
  }

  /// يسجل إن اليوم خلص وينقل لليوم الجاي.
  static Future<void> finishDay(SavedPlan s, int dayCount) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(_kNext, (s.nextDay + 1) % dayCount);
    await p.setInt(_kDone, s.done + 1);
    await p.setString(_kLast, DateTime.now().toIso8601String());
    changes.value++;
  }

  /// يختار يوم معين يكون هو الجاي (إذا المستخدم يريد يغير الترتيب).
  static Future<void> setNext(int day) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(_kNext, day);
    changes.value++;
  }
}
