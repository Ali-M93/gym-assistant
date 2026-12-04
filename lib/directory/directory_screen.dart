import 'package:flutter/material.dart';

import '../theme.dart';
import 'admin_screen.dart';
import 'api.dart';
import 'register_screen.dart';

/// تبويب «الدليل»: الجمات والكباتن، والتواصل وياهم بالواتساب أو الاتصال.
class DirectoryTab extends StatefulWidget {
  const DirectoryTab({super.key});

  @override
  State<DirectoryTab> createState() => _DirectoryTabState();
}

class _DirectoryTabState extends State<DirectoryTab> {
  ListingType _type = ListingType.gym;
  String? _gov;
  String _query = '';
  List<Listing>? _items;
  String? _error;
  int _mine = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _items = null;
      _error = null;
    });
    DirApi.myListings().then((l) {
      if (mounted) setState(() => _mine = l.length);
    });
    try {
      final items = await DirApi.browse(_type, _gov);
      if (mounted) setState(() => _items = items);
    } on ApiError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  List<Listing> get _filtered {
    final q = _query.trim();
    final all = _items ?? const <Listing>[];
    if (q.isEmpty) return all;
    return all
        .where((l) =>
            l.name.contains(q) ||
            l.area.contains(q) ||
            l.extra.values.any((v) => v.contains(q)))
        .toList();
  }

  Future<void> _openAdmin() async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const AdminScreen()));
  }

  Future<void> _register() async {
    final type = await showModalBottomSheet<ListingType>(
      context: context,
      backgroundColor: const Color(0xFF1C1530),
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('شنو تريد تسجّل؟',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            ),
            ListTile(
              leading: const Icon(Icons.store, color: AppColors.pink),
              title: const Text('جمّي'),
              subtitle: const Text('صاحب جم أو مسؤول عنه'),
              onTap: () => Navigator.pop(c, ListingType.gym),
            ),
            ListTile(
              leading: const Icon(Icons.sports, color: AppColors.pink),
              title: const Text('نفسي ككابتن'),
              subtitle: const Text('مدرب شخصي، بالجم أو أونلاين'),
              onTap: () => Navigator.pop(c, ListingType.coach),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (type == null || !mounted) return;
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => RegisterScreen(type: type)),
    );
    if (ok == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onLongPress: _openAdmin,
                    child: const Text('الدليل',
                        style: TextStyle(
                            fontSize: 24, fontWeight: FontWeight.w800)),
                  ),
                ),
                if (_mine > 0)
                  TextButton.icon(
                    onPressed: () async {
                      await Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => const MyListingsScreen()));
                      _load();
                    },
                    icon: const Icon(Icons.badge_outlined),
                    label: Text('تسجيلاتي ($_mine)'),
                  ),
              ],
            ),
            const Text('جمات وكباتن بكل العراق. تواصل وياهم مباشرة.',
                style: TextStyle(color: AppColors.muted)),
            const SizedBox(height: 12),
            SegmentedButton<ListingType>(
              segments: const [
                ButtonSegment(
                    value: ListingType.gym,
                    icon: Icon(Icons.store),
                    label: Text('الجمات')),
                ButtonSegment(
                    value: ListingType.coach,
                    icon: Icon(Icons.sports),
                    label: Text('الكباتن')),
              ],
              selected: {_type},
              onSelectionChanged: (s) {
                _type = s.first;
                _load();
              },
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _GovPicker(
                    value: _gov,
                    onChanged: (g) {
                      _gov = g;
                      _load();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: 'ابحث...',
                      isDense: true,
                      prefixIcon: const Icon(Icons.search, size: 20),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.08),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _register,
              icon: const Icon(Icons.add_business),
              label: const Text('سجّل جمك، أو سجّل نفسك ككابتن (مجاناً)'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 12),
            if (_error != null)
              _Message(
                  icon: Icons.wifi_off,
                  text: _error!,
                  action: TextButton(
                      onPressed: _load, child: const Text('حاول مرة ثانية')))
            else if (_items == null)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (items.isEmpty)
              _Message(
                icon: _type == ListingType.gym ? Icons.store : Icons.sports,
                text: _type == ListingType.gym
                    ? 'ماكو جمات هنا بعد. إذا عندك جم، سجّله وكون أول واحد!'
                    : 'ماكو كباتن هنا بعد. إذا إنت كابتن، سجّل نفسك وكون أول واحد!',
              )
            else
              for (final l in items) ...[
                ListingCard(listing: l),
                const SizedBox(height: 10),
              ],
            const SizedBox(height: 10),
            const Text(
              'المعلومات يكتبها أصحابها، وتنراجع قبل ما تنزل. تأكد بنفسك قبل أي اشتراك أو دفع.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _GovPicker extends StatelessWidget {
  final String? value;
  final ValueChanged<String?> onChanged;
  const _GovPicker({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      color: const Color(0xFF1C1530),
      onSelected: (v) => onChanged(v.isEmpty ? null : v),
      itemBuilder: (_) => [
        const PopupMenuItem(value: '', child: Text('كل المحافظات')),
        for (final g in govs) PopupMenuItem(value: g, child: Text(g)),
      ],
      child: Glass(
        radius: 14,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        child: Row(
          children: [
            Icon(Icons.place,
                size: 18,
                color: value == null ? AppColors.muted : AppColors.pink),
            const SizedBox(width: 6),
            Expanded(
              child: Text(value ?? 'كل المحافظات',
                  overflow: TextOverflow.ellipsis),
            ),
            const Icon(Icons.expand_more, size: 18, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String text;
  final Widget? action;
  const _Message({required this.icon, required this.text, this.action});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 30),
      child: Column(
        children: [
          Icon(icon, size: 48, color: AppColors.muted),
          const SizedBox(height: 10),
          Text(text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted)),
          if (action != null) action!,
        ],
      ),
    );
  }
}

/// كارت جم أو كابتن، ويا أزرار الواتساب والاتصال.
class ListingCard extends StatelessWidget {
  final Listing listing;
  final Widget? footer;
  const ListingCard({super.key, required this.listing, this.footer});

  List<String> get _tags {
    final x = listing.extra;
    return [
      if (x['gender'] != null) x['gender']!,
      if (listing.type == ListingType.coach && x['online'] == 'نعم')
        'أونلاين',
      if (x['specialty'] != null) x['specialty']!,
      if (x['price'] != null) x['price']!,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = listing;
    final x = l.extra;
    final lines = <(IconData, String)>[
      if (x['address'] != null) (Icons.place_outlined, x['address']!),
      if (x['hours'] != null) (Icons.schedule, x['hours']!),
      if (x['gyms'] != null) (Icons.store_outlined, 'يدرّب بـ: ${x['gyms']}'),
    ];
    return Glass(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: AppColors.purple.withValues(alpha: 0.4),
                child: Icon(
                    l.type == ListingType.gym ? Icons.store : Icons.sports,
                    color: Colors.white),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.name,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w800)),
                    Text(l.place,
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
          if (_tags.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 4, children: [
              for (final t in _tags) Tag(t),
            ]),
          ],
          for (final (icon, text) in lines)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 16, color: AppColors.muted),
                  const SizedBox(width: 6),
                  Expanded(
                      child: Text(text, style: const TextStyle(fontSize: 13))),
                ],
              ),
            ),
          if (x['about'] != null) ...[
            const SizedBox(height: 6),
            Text(x['about']!,
                style: const TextStyle(color: AppColors.muted, fontSize: 13)),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => openWhatsApp(l.whatsapp, l.name),
                  icon: const Icon(Icons.chat),
                  label: const Text('واتساب'),
                  style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF25D366),
                      foregroundColor: Colors.white),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => callPhone(l.phone),
                  icon: const Icon(Icons.call),
                  label: const Text('اتصال'),
                ),
              ),
            ],
          ),
          if (footer != null) footer!,
        ],
      ),
    );
  }
}
