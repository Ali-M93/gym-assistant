import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/plan.dart';

/// الخطة المعتمدة وتقدم المستخدم بيها.
class SavedPlan {
  final PlanRequest request;
  final int nextDay; // رقم اليوم الجاي بالخطة (من 0)
  final int done; // كم يوم تمرين خلص
  final DateTime? lastDone;
  const SavedPlan(this.request, this.nextDay, this.done, this.lastDone);
}

class PlanStore {
  static const _kReq = 'plan_request';
  static const _kNext = 'plan_next_day';
  static const _kDone = 'plan_done';
  static const _kLast = 'plan_last_done';

  /// تتغير كل ما تنحفظ خطة أو يخلص يوم، حتى الشاشات تتحدث.
  static final changes = ValueNotifier<int>(0);

  static Future<SavedPlan?> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_kReq);
    if (raw == null) return null;
    try {
      final req =
          PlanRequest.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      final last = p.getString(_kLast);
      return SavedPlan(
        req,
        (p.getInt(_kNext) ?? 0) % req.days,
        p.getInt(_kDone) ?? 0,
        last == null ? null : DateTime.tryParse(last),
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> save(PlanRequest r) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kReq, jsonEncode(r.toJson()));
    await p.setInt(_kNext, 0);
    await p.setInt(_kDone, 0);
    await p.remove(_kLast);
    changes.value++;
  }

  static Future<void> clear() async {
    final p = await SharedPreferences.getInstance();
    for (final k in [_kReq, _kNext, _kDone, _kLast]) {
      await p.remove(k);
    }
    changes.value++;
  }

  /// يسجل إن اليوم خلص وينقل لليوم الجاي.
  static Future<void> finishDay(SavedPlan s) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(_kNext, (s.nextDay + 1) % s.request.days);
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
