import 'package:flutter/material.dart';

import '../theme.dart';
import 'api.dart';
import 'directory_screen.dart';

/// لوحة إدارة الدليل (لعلي بس): تنفتح بضغطة طويلة على كلمة «الدليل»
/// وتحتاج مفتاح الإدارة (GitHub Secret: GYM_ADMIN_KEY).
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  String? _key;
  String _status = 'pending';
  List<Listing>? _items;
  String? _error;

  @override
  void initState() {
    super.initState();
    DirApi.adminKey().then((k) {
      if (!mounted) return;
      if (k == null) {
        _askKey();
      } else {
        _key = k;
        _load();
      }
    });
  }

  Future<void> _askKey() async {
    final ctrl = TextEditingController();
    final k = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        title: const Text('مفتاح الإدارة'),
        content: TextField(
          controller: ctrl,
          obscureText: true,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'GYM_ADMIN_KEY'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(c, ctrl.text.trim()),
              child: const Text('دخول')),
        ],
      ),
    );
    if (!mounted) return;
    if (k == null || k.isEmpty) {
      Navigator.of(context).pop();
      return;
    }
    _key = k;
    await _load(saveKeyOnSuccess: true);
  }

  Future<void> _load({bool saveKeyOnSuccess = false}) async {
    setState(() {
      _items = null;
      _error = null;
    });
    try {
      final items = await DirApi.adminList(_key!, _status);
      if (saveKeyOnSuccess) await DirApi.setAdminKey(_key);
      if (mounted) setState(() => _items = items);
    } on ApiError catch (e) {
      if (e.message == 'مو مسموح') {
        await DirApi.setAdminKey(null);
        if (!mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('المفتاح غلط')));
        await _askKey();
        return;
      }
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _act(Listing l, String action) async {
    var note = '';
    if (action == 'reject') {
      final ctrl = TextEditingController();
      final r = await showDialog<String>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('سبب الرفض'),
          content: TextField(
            controller: ctrl,
            decoration:
                const InputDecoration(hintText: 'يشوفه صاحب التسجيل (اختياري)'),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
            FilledButton(
                onPressed: () => Navigator.pop(c, ctrl.text.trim()),
                child: const Text('ارفض')),
          ],
        ),
      );
      if (r == null) return;
      note = r;
    }
    if (!mounted) return;
    if (action == 'delete') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text('تحذف «${l.name}» نهائياً؟'),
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
    }
    try {
      await DirApi.adminAction(_key!, l.id, action, note: note);
      _load();
    } on ApiError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('إدارة الدليل'),
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        actions: [
          IconButton(
            tooltip: 'خروج',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await DirApi.setAdminKey(null);
              if (context.mounted) Navigator.of(context).pop();
            },
          ),
        ],
      ),
      body: SpaceBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'pending', label: Text('تنتظر')),
                  ButtonSegment(value: 'approved', label: Text('منشورة')),
                  ButtonSegment(value: 'rejected', label: Text('مرفوضة')),
                ],
                selected: {_status},
                onSelectionChanged: (s) {
                  _status = s.first;
                  if (_key != null) _load();
                },
              ),
              const SizedBox(height: 12),
              if (_error != null)
                Text(_error!, style: const TextStyle(color: AppColors.muted))
              else if (items == null)
                const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (items.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(30),
                  child: Text('ماكو شي هنا',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted)),
                )
              else
                for (final l in items) ...[
                  ListingCard(
                    listing: l,
                    footer: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              '${typeLabels[l.type]} • ${l.phone}${l.note.isNotEmpty ? ' • السبب: ${l.note}' : ''}',
                              style: const TextStyle(
                                  color: AppColors.muted, fontSize: 12)),
                          Wrap(
                            spacing: 4,
                            children: [
                              if (_status != 'approved')
                                TextButton.icon(
                                  onPressed: () => _act(l, 'approve'),
                                  icon: const Icon(Icons.check,
                                      color: Color(0xFF25D366)),
                                  label: const Text('قبول'),
                                ),
                              if (_status != 'rejected')
                                TextButton.icon(
                                  onPressed: () => _act(l, 'reject'),
                                  icon: const Icon(Icons.block),
                                  label: const Text('رفض'),
                                ),
                              TextButton.icon(
                                onPressed: () => _act(l, 'delete'),
                                icon: const Icon(Icons.delete_outline),
                                label: const Text('حذف'),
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
