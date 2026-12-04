import 'package:flutter/material.dart';

import '../screens/plan_widgets.dart';
import '../theme.dart';
import 'api.dart';
import 'directory_screen.dart';

/// تسجيل جم أو كابتن جديد، أو تعديل تسجيل موجود.
class RegisterScreen extends StatefulWidget {
  final ListingType type;
  final MyListing? mine; // موجود = تعديل
  final Listing? current;
  const RegisterScreen(
      {super.key, required this.type, this.mine, this.current});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _c = <String, TextEditingController>{};
  String? _gov;
  String? _gender;
  bool _online = false;
  bool _busy = false;

  bool get _gym => widget.type == ListingType.gym;
  List<String> get _genders =>
      _gym ? const ['رجال', 'نساء', 'مختلط'] : const ['رجال', 'نساء', 'الكل'];

  TextEditingController _ctl(String k) =>
      _c.putIfAbsent(k, () => TextEditingController());

  @override
  void initState() {
    super.initState();
    final l = widget.current;
    if (l != null) {
      _ctl('name').text = l.name;
      _ctl('area').text = l.area;
      _ctl('phone').text = l.phone;
      if (l.whatsapp != l.phone) _ctl('whatsapp').text = l.whatsapp;
      for (final e in l.extra.entries) {
        _ctl(e.key).text = e.value;
      }
      _gov = govs.contains(l.gov) ? l.gov : null;
      _gender = l.extra['gender'];
      _online = l.extra['online'] == 'نعم';
    }
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, String> _body() {
    String t(String k) => _ctl(k).text.trim();
    final keys = _gym
        ? ['name', 'area', 'phone', 'whatsapp', 'address', 'hours', 'price', 'about']
        : ['name', 'area', 'phone', 'whatsapp', 'specialty', 'gyms', 'price', 'about'];
    return {
      for (final k in keys)
        if (t(k).isNotEmpty) k: t(k),
      'gov': _gov ?? '',
      if (_gender != null) 'gender': _gender!,
      if (!_gym && _online) 'online': 'نعم',
    };
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    if (_gov == null) {
      _snack('اختار المحافظة');
      return;
    }
    setState(() => _busy = true);
    try {
      if (widget.mine != null) {
        await DirApi.update(widget.mine!, _body());
      } else {
        await DirApi.register(widget.type, _body());
      }
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('وصل طلبك ✅'),
          content: Text(widget.mine != null
              ? 'التعديل وصل، ويرجع يطلع للناس بعد المراجعة.'
              : 'شكراً! نراجع المعلومات ويطلع ${_gym ? 'جمك' : 'اسمك'} بالدليل بعد الموافقة. تكدر تشوف الحالة من «تسجيلاتي».'),
          actions: [
            FilledButton(
                onPressed: () => Navigator.pop(c), child: const Text('تمام')),
          ],
        ),
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ApiError catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  String? _phoneCheck(String? v, {bool optional = false}) {
    final d = (v ?? '').replaceAll(RegExp(r'\D'), '');
    if (d.isEmpty) return optional ? null : 'اكتب الرقم';
    final ok = RegExp(r'^(0|964|00964)?7\d{9}$').hasMatch(d);
    return ok ? null : 'رقم عراقي مثل 07xxxxxxxxx';
  }

  Widget _field(String k, String label,
      {String? hint,
      int maxLines = 1,
      int? maxLength,
      TextInputType? keyboard,
      String? Function(String?)? validator}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: _ctl(k),
        maxLines: maxLines,
        maxLength: maxLength,
        keyboardType: keyboard,
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          filled: true,
          fillColor: Colors.white.withValues(alpha: 0.08),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.mine != null;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(editing
            ? 'عدّل التسجيل'
            : (_gym ? 'سجّل جمك' : 'سجّل ككابتن')),
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
      ),
      body: SpaceBackground(
        child: SafeArea(
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                _field('name', _gym ? 'اسم الجم *' : 'اسمك *',
                    maxLength: 80,
                    validator: (v) => (v ?? '').trim().length < 2
                        ? 'اكتب الاسم'
                        : null),
                DropdownButtonFormField<String>(
                  initialValue: _gov,
                  dropdownColor: const Color(0xFF1C1530),
                  decoration: InputDecoration(
                    labelText: 'المحافظة *',
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.08),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  items: [
                    for (final g in govs)
                      DropdownMenuItem(value: g, child: Text(g)),
                  ],
                  onChanged: (v) => setState(() => _gov = v),
                ),
                const SizedBox(height: 12),
                _field('area', 'المنطقة', hint: 'مثلاً: الكرادة، المنصور'),
                if (_gym)
                  _field('address', 'العنوان بالتفصيل',
                      hint: 'أقرب نقطة دالة', maxLines: 2),
                _field('phone', 'رقم الهاتف *',
                    hint: '07xxxxxxxxx',
                    keyboard: TextInputType.phone,
                    validator: (v) => _phoneCheck(v)),
                _field('whatsapp', 'رقم الواتساب (إذا غير رقم الهاتف)',
                    hint: '07xxxxxxxxx',
                    keyboard: TextInputType.phone,
                    validator: (v) => _phoneCheck(v, optional: true)),
                Text(_gym ? 'الجم لـ' : 'تدرّب',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final g in _genders)
                      ChoiceChip(
                        label: Text(g),
                        selected: _gender == g,
                        showCheckmark: false,
                        selectedColor:
                            AppColors.purple.withValues(alpha: 0.55),
                        onSelected: (on) =>
                            setState(() => _gender = on ? g : null),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_gym) ...[
                  _field('hours', 'أوقات الدوام',
                      hint: 'مثلاً: 6 الصبح – 12 بالليل، الجمعة عطلة'),
                  _field('price', 'الاشتراك',
                      hint: 'مثلاً: 35 ألف بالشهر'),
                  _field('about', 'عن الجم',
                      hint: 'الأجهزة، مسبح، ساونا، كارديو، كابتن موجود…',
                      maxLines: 4,
                      maxLength: 600),
                ] else ...[
                  _field('specialty', 'التخصص',
                      hint: 'مثلاً: تضخيم، تنشيف، باور لفتنك، تأهيل'),
                  _field('gyms', 'تدرّب بأي جم؟',
                      hint: 'اسم الجم أو الجمات'),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('أدرّب أونلاين أيضاً'),
                    value: _online,
                    onChanged: (v) => setState(() => _online = v),
                  ),
                  _field('price', 'السعر',
                      hint: 'مثلاً: 50 ألف بالشهر، أو الخطة 25 ألف'),
                  _field('about', 'عن نفسك',
                      hint: 'خبرتك، شهاداتك، بطولات…',
                      maxLines: 4,
                      maxLength: 600),
                ],
                const SizedBox(height: 8),
                BigButton(
                  label: _busy
                      ? 'لحظة...'
                      : (editing ? 'احفظ التعديل' : 'أرسل التسجيل'),
                  icon: Icons.send,
                  onPressed: _busy ? null : _submit,
                ),
                const SizedBox(height: 10),
                const Text(
                  'رقمك راح يطلع للناس حتى يتواصلون وياك. التسجيل ينراجع قبل ما ينزل.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// تسجيلاتي: الحالة (قيد المراجعة، منشور، مرفوض)، تعديل وحذف.
class MyListingsScreen extends StatefulWidget {
  const MyListingsScreen({super.key});

  @override
  State<MyListingsScreen> createState() => _MyListingsScreenState();
}

class _MyListingsScreenState extends State<MyListingsScreen> {
  List<(MyListing, Listing?, String?)>? _rows;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final mine = await DirApi.myListings();
    final rows = <(MyListing, Listing?, String?)>[];
    for (final m in mine) {
      try {
        rows.add((m, await DirApi.fetchMine(m), null));
      } on ApiError catch (e) {
        rows.add((m, null, e.message));
      }
    }
    if (mounted) setState(() => _rows = rows);
  }

  static (String, Color) _status(String? s) => switch (s) {
        'approved' => ('منشور ✅', const Color(0xFF25D366)),
        'rejected' => ('مرفوض', Colors.redAccent),
        _ => ('قيد المراجعة ⏳', AppColors.pink),
      };

  Future<void> _delete(MyListing m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('تحذف التسجيل؟'),
        content: Text('«${m.name}» راح ينشال من الدليل.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('لا')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('احذف')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await DirApi.remove(m);
    } on ApiError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('تسجيلاتي'),
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
      ),
      body: SpaceBackground(
        child: SafeArea(
          child: rows == null
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    if (rows.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(30),
                        child: Text('ماكو تسجيلات من هذا التلفون',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.muted)),
                      ),
                    for (final (m, l, error) in rows) ...[
                      if (l == null)
                        Glass(
                          child: ListTile(
                            title: Text(m.name),
                            subtitle: Text(error ?? ''),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _delete(m),
                            ),
                          ),
                        )
                      else
                        ListingCard(
                          listing: l,
                          footer: Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Builder(builder: (_) {
                                  final (t, c) = _status(l.status);
                                  return Align(
                                    alignment:
                                        AlignmentDirectional.centerStart,
                                    child: Tag(t, color: c),
                                  );
                                }),
                                if (l.status == 'rejected' &&
                                    l.note.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text('السبب: ${l.note}',
                                        style: const TextStyle(
                                            color: AppColors.muted)),
                                  ),
                                Row(
                                  children: [
                                    TextButton.icon(
                                      onPressed: () async {
                                        final ok = await Navigator.of(context)
                                            .push<bool>(MaterialPageRoute(
                                          builder: (_) => RegisterScreen(
                                              type: m.type,
                                              mine: m,
                                              current: l),
                                        ));
                                        if (ok == true) _load();
                                      },
                                      icon: const Icon(Icons.edit),
                                      label: const Text('عدّل'),
                                    ),
                                    TextButton.icon(
                                      onPressed: () => _delete(m),
                                      icon: const Icon(Icons.delete_outline),
                                      label: const Text('احذف'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 10),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}
