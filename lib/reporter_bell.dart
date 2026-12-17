import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

Future<void> openReporterInbox(
  BuildContext context,
  ReporterBell source,
) async {
  await Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => _Inbox(source)));
}

class ReporterBell extends StatefulWidget {
  const ReporterBell({
    super.key,
    required this.base,
    required this.token,
    required this.detail,
    this.mobile = false,
  });
  final String base;
  final Future<String?> Function() token;
  final Future<Widget> Function(String) detail;
  final bool mobile;
  @override
  State<ReporterBell> createState() => _BellState();
}

class _Api {
  final ReporterBell source;
  _Api(this.source);
  Future<Map<String, dynamic>> call(String path, {bool patch = false}) async {
    final token = await source.token();
    if (token == null || token.isEmpty) throw StateError('login');
    final uri = Uri.parse('${source.base}/notifications$path');
    final headers = {
      'Authorization': 'Bearer $token',
      'Accept': 'application/json',
    };
    final res =
        await (patch
                ? http.patch(uri, headers: headers)
                : http.get(uri, headers: headers))
            .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) throw StateError('HTTP ${res.statusCode}');
    final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    if (data['success'] != true) throw StateError('response');
    return data;
  }
}

class _BellState extends State<ReporterBell> {
  int count = 0;
  int generation = 0;
  late final Timer timer;
  @override
  void initState() {
    super.initState();
    check();
    timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (ModalRoute.of(context)?.isCurrent == true &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed)
        check();
    });
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  Future<void> check() async {
    final current = ++generation;
    try {
      final data = await _Api(widget).call('/unread-count');
      if (mounted && generation == current)
        setState(() => count = data['count'] as int);
    } catch (_) {
      /* Keep the last known count. Opening the inbox offers retry. */
    }
  }

  @override
  Widget build(BuildContext context) {
    final source = widget;
    return IconButton(
      tooltip: count == 0 ? 'Notifikasi' : '$count belum dibaca',
      style: source.mobile
          ? IconButton.styleFrom(
              backgroundColor: const Color(0xffe6f1fc),
              fixedSize: const Size(44, 44),
            )
          : null,
      icon: Badge(
        isLabelVisible: count > 0,
        backgroundColor: const Color(0xffc82736),
        textColor: Colors.white,
        label: Text(count > 99 ? '99+' : '$count'),
        child: Icon(
          Icons.notifications_none_rounded,
          color: const Color(0xff1768c1),
          size: source.mobile ? 24 : 28,
        ),
      ),
      onPressed: () async {
        await Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => _Inbox(source)));
        if (mounted) await check();
      },
    );
  }
}

class _Inbox extends StatefulWidget {
  const _Inbox(this.source);
  final ReporterBell source;
  @override
  State<_Inbox> createState() => _InboxState();
}

class _InboxState extends State<_Inbox> {
  late final api = _Api(widget.source);
  List<Map<String, dynamic>> items = [];
  int page = 1, last = 1;
  bool busy = false, failed = false;
  Timer? timer;
  @override
  void initState() {
    super.initState();
    load(1);
    timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (page == 1 &&
          ModalRoute.of(context)?.isCurrent == true &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed)
        load(1);
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> load(int target, {bool all = false}) async {
    if (busy) return;
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      if (all) await api.call('/read-all', patch: true);
      final result = await api.call('?page=$target');
      final data = result['data'] as Map<String, dynamic>;
      if (mounted)
        setState(() {
          items = List<Map<String, dynamic>>.from(data['data'] as List);
          page = target;
          last = data['last_page'] as int;
        });
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> open(Map<String, dynamic> item) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final detail = await widget.source.detail(item['report_id'].toString());
      if (!mounted) return;
      if (item['read'] != true) {
        try {
          await api.call('/${item["id"]}/read', patch: true);
          if (mounted) setState(() => item['read'] = true);
        } catch (_) {
          if (mounted)
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Status baca belum tersimpan.')),
            );
        }
      }
      if (!mounted) return;
      await Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => detail));
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Detail laporan belum dapat dibuka.')),
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
    if (mounted) await load(page);
  }

  String date(dynamic raw) {
    final d = DateTime.tryParse('$raw')?.toLocal();
    if (d == null) return '';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year}  ${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    const blue = Color(0xff1768c1);
    return Scaffold(
      backgroundColor: const Color(0xfff4f7fb),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xff17385d),
        title: const Text('Notifikasi'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: busy ? null : () => load(1),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 740),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: busy || items.isEmpty
                        ? null
                        : () => load(page, all: true),
                    icon: const Icon(Icons.done_all),
                    label: const Text('Tandai semua sudah dibaca'),
                  ),
                ),
                SizedBox(
                  height: 3,
                  child: busy ? const LinearProgressIndicator() : null,
                ),
                if (failed)
                  TextButton(
                    onPressed: () => load(page),
                    child: const Text('Gagal memuat notifikasi. Coba lagi'),
                  ),
                Expanded(
                  child: items.isEmpty
                      ? Center(
                          child: Text(
                            busy || failed
                                ? ''
                                : 'Belum ada notifikasi laporan.',
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: () => load(1),
                          child: ListView.builder(
                            key: ValueKey(page),
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(12),
                            itemCount: items.length,
                            itemBuilder: (_, i) {
                              final row = items[i];
                              final unread = row['read'] != true;
                              return Card(
                                elevation: 0,
                                color: unread
                                    ? const Color(0xffe4f0ff)
                                    : Colors.white,
                                margin: const EdgeInsets.only(bottom: 10),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 6,
                                  ),
                                  leading: Badge(
                                    isLabelVisible: unread,
                                    child: const Icon(
                                      Icons.description_outlined,
                                      color: blue,
                                    ),
                                  ),
                                  title: Text(
                                    '${row["title"]}',
                                    style: TextStyle(
                                      color: const Color(0xff17385d),
                                      fontWeight: unread
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${row["report_number"]}\n${date(row["created_at"])}',
                                  ),
                                  trailing: const Icon(
                                    Icons.chevron_right,
                                    color: blue,
                                  ),
                                  onTap: busy ? null : () => open(row),
                                ),
                              );
                            },
                          ),
                        ),
                ),
                if (last > 1)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        onPressed: busy || page == 1
                            ? null
                            : () => load(page - 1),
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Text('$page / $last'),
                      IconButton(
                        onPressed: busy || page >= last
                            ? null
                            : () => load(page + 1),
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
