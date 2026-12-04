import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

/// رابط سيرفر الدليل (Cloudflare Worker). ينبدل بـ --dart-define=API_URL=…
const _apiDefault = String.fromEnvironment(
  'API_URL',
  defaultValue: 'https://gym-assistant.ali-m93893110.workers.dev',
);

/// بالويب نفس الـ Worker يقدّم التطبيق والسيرفر، فنستعمل نفس الرابط.
String get apiBase => kIsWeb ? Uri.base.origin : _apiDefault;

const govs = [
  'بغداد', 'البصرة', 'نينوى', 'أربيل', 'السليمانية', 'دهوك', 'حلبجة',
  'كركوك', 'الأنبار', 'ديالى', 'صلاح الدين', 'بابل', 'كربلاء', 'النجف',
  'واسط', 'القادسية', 'ذي قار', 'ميسان', 'المثنى',
];

enum ListingType { gym, coach }

const typeLabels = {ListingType.gym: 'جم', ListingType.coach: 'كابتن'};

class Listing {
  final String id;
  final ListingType type;
  final String name;
  final String gov;
  final String area;
  final String phone;
  final String whatsapp;
  final Map<String, String> extra; // address, gender, hours, price, about, specialty, gyms, online
  final String? status; // للمالك والإدارة بس
  final String note;

  const Listing({
    required this.id,
    required this.type,
    required this.name,
    required this.gov,
    required this.area,
    required this.phone,
    required this.whatsapp,
    required this.extra,
    this.status,
    this.note = '',
  });

  static const _base = {
    'id', 'type', 'name', 'gov', 'area', 'phone', 'whatsapp', 'status',
    'note', 'updated'
  };

  factory Listing.fromJson(Map<String, dynamic> j) => Listing(
        id: j['id'] as String,
        type: j['type'] == 'coach' ? ListingType.coach : ListingType.gym,
        name: j['name'] as String? ?? '',
        gov: j['gov'] as String? ?? '',
        area: j['area'] as String? ?? '',
        phone: j['phone'] as String? ?? '',
        whatsapp: j['whatsapp'] as String? ?? (j['phone'] as String? ?? ''),
        extra: {
          for (final e in j.entries)
            if (!_base.contains(e.key) && e.value is String)
              e.key: e.value as String
        },
        status: j['status'] as String?,
        note: j['note'] as String? ?? '',
      );

  String get place => area.isEmpty ? gov : '$gov • $area';
}

class ApiError implements Exception {
  final String message;
  ApiError(this.message);
  @override
  String toString() => message;
}

/// تسجيل سوّاه هذا الجهاز: نحفظ المفتاح حتى يكدر يعدّل أو يحذف.
class MyListing {
  final String id;
  final String key;
  final ListingType type;
  final String name;
  const MyListing(this.id, this.key, this.type, this.name);

  Map<String, dynamic> toJson() =>
      {'id': id, 'key': key, 'type': type.name, 'name': name};
  factory MyListing.fromJson(Map<String, dynamic> j) => MyListing(
        j['id'] as String,
        j['key'] as String,
        ListingType.values.byName(j['type'] as String),
        j['name'] as String? ?? '',
      );
}

class DirApi {
  static const _kMine = 'dir_mine';
  static const _kAdmin = 'dir_admin_key';
  static const _timeout = Duration(seconds: 20);

  static Uri _u(String path, [Map<String, String>? q]) =>
      Uri.parse('$apiBase$path').replace(queryParameters: q);

  static dynamic _decode(http.Response r) {
    dynamic body;
    try {
      body = jsonDecode(utf8.decode(r.bodyBytes));
    } catch (_) {
      throw ApiError('السيرفر ما رد صح (${r.statusCode})');
    }
    if (r.statusCode >= 400) {
      final msg = body is Map ? body['error'] as String? : null;
      throw ApiError(msg ?? 'صار خطأ (${r.statusCode})');
    }
    return body;
  }

  static Future<T> _guard<T>(Future<T> Function() f) async {
    try {
      return await f();
    } on ApiError {
      rethrow;
    } catch (_) {
      throw ApiError('ماكو اتصال بالنت، أو السيرفر بعده ما شغال');
    }
  }

  static Map<String, String> _h([Map<String, String>? more]) =>
      {'Content-Type': 'application/json', ...?more};

  // ---------------- عام ----------------

  static Future<List<Listing>> browse(ListingType type, String? gov) =>
      _guard(() async {
        final r = await http
            .get(_u('/listings', {'type': type.name, if (gov != null) 'gov': gov}))
            .timeout(_timeout);
        final items = (_decode(r)['items'] as List).cast<Map<String, dynamic>>();
        return items.map(Listing.fromJson).toList();
      });

  static Future<MyListing> register(
          ListingType type, Map<String, String> body) =>
      _guard(() async {
        final r = await http
            .post(_u('/listings'),
                headers: _h(),
                body: jsonEncode({...body, 'type': type.name}))
            .timeout(_timeout);
        final j = _decode(r) as Map<String, dynamic>;
        final mine =
            MyListing(j['id'] as String, j['key'] as String, type, body['name'] ?? '');
        final list = await myListings();
        await _saveMine([...list, mine]);
        return mine;
      });

  // ---------------- المالك ----------------

  static Future<List<MyListing>> myListings() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_kMine);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List)
          .map((e) => MyListing.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> _saveMine(List<MyListing> l) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kMine, jsonEncode([for (final m in l) m.toJson()]));
  }

  static Future<Listing> fetchMine(MyListing m) => _guard(() async {
        final r = await http
            .get(_u('/listings/${m.id}'), headers: _h({'X-Edit-Key': m.key}))
            .timeout(_timeout);
        return Listing.fromJson(_decode(r) as Map<String, dynamic>);
      });

  static Future<void> update(MyListing m, Map<String, String> body) =>
      _guard(() async {
        final r = await http
            .put(_u('/listings/${m.id}'),
                headers: _h({'X-Edit-Key': m.key}), body: jsonEncode(body))
            .timeout(_timeout);
        _decode(r);
        final list = await myListings();
        await _saveMine([
          for (final x in list)
            x.id == m.id ? MyListing(m.id, m.key, m.type, body['name'] ?? m.name) : x
        ]);
      });

  static Future<void> remove(MyListing m) => _guard(() async {
        final r = await http
            .delete(_u('/listings/${m.id}'), headers: _h({'X-Edit-Key': m.key}))
            .timeout(_timeout);
        // إذا انحذف من قبل (مثلاً الإدارة)، نشيله من الجهاز بكل الأحوال.
        if (r.statusCode != 404) _decode(r);
        final list = await myListings();
        await _saveMine([for (final x in list) if (x.id != m.id) x]);
      });

  // ---------------- الإدارة ----------------

  static Future<String?> adminKey() async =>
      (await SharedPreferences.getInstance()).getString(_kAdmin);

  static Future<void> setAdminKey(String? k) async {
    final p = await SharedPreferences.getInstance();
    if (k == null) {
      await p.remove(_kAdmin);
    } else {
      await p.setString(_kAdmin, k);
    }
  }

  static Future<List<Listing>> adminList(String key, String status) =>
      _guard(() async {
        final r = await http
            .get(_u('/admin/listings', {'status': status}),
                headers: _h({'X-Admin-Key': key}))
            .timeout(_timeout);
        final items = (_decode(r)['items'] as List).cast<Map<String, dynamic>>();
        return items.map(Listing.fromJson).toList();
      });

  static Future<void> adminAction(String key, String id, String action,
          {String note = ''}) =>
      _guard(() async {
        final http.Response r;
        if (action == 'delete') {
          r = await http
              .delete(_u('/admin/listings/$id'),
                  headers: _h({'X-Admin-Key': key}))
              .timeout(_timeout);
        } else {
          r = await http
              .post(_u('/admin/listings/$id/$action'),
                  headers: _h({'X-Admin-Key': key}),
                  body: jsonEncode({'note': note}))
              .timeout(_timeout);
        }
        _decode(r);
      });
}

// ---------------- التواصل ----------------

String _intl(String phone) =>
    phone.startsWith('0') ? '964${phone.substring(1)}' : phone;

Future<bool> openWhatsApp(String phone, String name) {
  final text = Uri.encodeComponent('السلام عليكم، شفتك بتطبيق مساعد الجم ($name)');
  return launchUrl(Uri.parse('https://wa.me/${_intl(phone)}?text=$text'),
      mode: LaunchMode.externalApplication);
}

Future<bool> callPhone(String phone) => launchUrl(Uri.parse('tel:$phone'));
