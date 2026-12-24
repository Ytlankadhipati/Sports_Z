import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

import '../../../shared/theme/app_theme.dart';
import '../data/m5_repository.dart';

String m5Error(Object e) => e.toString();

const mimeTypes = {
  'jpg': 'image/jpeg',
  'jpeg': 'image/jpeg',
  'png': 'image/png',
  'webp': 'image/webp',
  'mp4': 'video/mp4',
  'pdf': 'application/pdf',
};

class M5RecordsScreen extends StatefulWidget {
  const M5RecordsScreen({
    super.key,
    required this.title,
    required this.load,
    required this.kind,
    this.repository,
    this.openAddOnStart = false,
  });

  final String title;
  final String kind;
  final M5Repository? repository;
  final bool openAddOnStart;
  final Future<List<dynamic>> Function(M5Repository repository) load;

  @override
  State<M5RecordsScreen> createState() => _M5RecordsScreenState();
}

class _M5RecordsScreenState extends State<M5RecordsScreen> {
  late final M5Repository repo;
  late Future<List<dynamic>> future;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    repo = widget.repository ?? M5Repository();
    future = widget.load(repo);
    if (widget.openAddOnStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) add();
      });
    }
  }

  Future<void> refresh() async {
    if (!mounted) return;
    final next = widget.load(repo);
    setState(() {
      future = next;
    });
    try {
      await next;
    } catch (_) {}
  }

  void message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action();
      await refresh();
    } catch (e) {
      message(m5Error(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> add() async {
    if (widget.kind == 'media' || widget.kind == 'documents') {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
              M5UploadScreen(repo: repo, document: widget.kind == 'documents'),
        ),
      );
      await refresh();
      return;
    }
    if (widget.kind == 'verification') {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => M5VerificationForm(repo: repo)),
      );
      await refresh();
      return;
    }
    final fields = widget.kind == 'performance'
        ? ['Sport ID', 'Metric key', 'Value', 'Unit', 'Notes']
        : ['Title', 'Description', 'Sport ID'];
    final data = await m5Form(
      context,
      'Add ${widget.kind == 'performance' ? 'performance' : 'achievement'}',
      fields,
    );
    if (data == null) return;
    await run(() async {
      if (widget.kind == 'performance') {
        final value = double.tryParse(data[2]);
        if (value == null || !value.isFinite) {
          throw Exception('Enter a finite number');
        }
        await repo.addPerformance({
          'sport_id': data[0],
          'metric_key': data[1],
          'value': value,
          'unit': data[3],
          'notes': data[4],
          'recorded_at': DateTime.now().toUtc().toIso8601String(),
        });
      } else {
        await repo.addAchievement({
          'title': data[0],
          'description': data[1],
          if (data[2].isNotEmpty) 'sport_id': data[2],
        });
      }
      message('Record saved');
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.secondaryBackground,
    appBar: AppBar(
      title: Text(widget.title),
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
      actions: [
        IconButton(
          tooltip: 'Refresh',
          onPressed: busy ? null : refresh,
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: busy ? null : add,
      backgroundColor: AppColors.gold,
      foregroundColor: Colors.white,
      icon: const Icon(Icons.add),
      label: Text(
        widget.kind == 'media' || widget.kind == 'documents'
            ? 'Upload'
            : widget.kind == 'verification'
            ? 'Request'
            : 'Add',
      ),
    ),
    body: Column(
      children: [
        if (busy) const LinearProgressIndicator(color: AppColors.gold),
        Expanded(
          child: FutureBuilder<List<dynamic>>(
            future: future,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.gold),
                );
              }
              if (snap.hasError) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline, color: AppColors.error),
                      const Text('Could not load records'),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          '${snap.error}',
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      TextButton(onPressed: refresh, child: const Text('Retry')),
                    ],
                  ),
                );
              }
              final rows = snap.data ?? [];
              if (rows.isEmpty) {
                return const Center(
                  child: Text('Nothing here yet. Use the add button.'),
                );
              }
              return RefreshIndicator(
                color: AppColors.gold,
                onRefresh: refresh,
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: rows.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final row = Map<String, dynamic>.from(rows[i] as Map);
                    return Material(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(color: AppColors.border),
                        ),
                        leading: const CircleAvatar(
                          backgroundColor: AppColors.lightGold,
                          child: Icon(Icons.sports, color: AppColors.deepAccent),
                        ),
                        title: Text(
                          '${row['title'] ?? row['metric_key'] ?? row['filename'] ?? row['domain'] ?? 'Record'}',
                        ),
                        subtitle: Text(
                          '${row['value'] ?? ''} ${row['unit'] ?? ''} ${row['verification_status'] ?? row['status'] ?? ''}'
                              .trim(),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => M5DetailScreen(
                                repo: repo,
                                kind: widget.kind,
                                id: row['public_id'] as String,
                              ),
                            ),
                          );
                          await refresh();
                        },
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
}

Future<List<String>?> m5Form(
  BuildContext context,
  String title,
  List<String> labels, [
  List<String>? initial,
]) {
  return showDialog<List<String>>(
    context: context,
    builder: (_) => _M5FormDialog(title: title, labels: labels, initial: initial),
  );
}

class _M5FormDialog extends StatefulWidget {
  const _M5FormDialog({
    required this.title,
    required this.labels,
    this.initial,
  });

  final String title;
  final List<String> labels;
  final List<String>? initial;

  @override
  State<_M5FormDialog> createState() => _M5FormDialogState();
}

class _M5FormDialogState extends State<_M5FormDialog> {
  late final List<TextEditingController> _controllers = List.generate(
    widget.labels.length,
    (i) => TextEditingController(text: widget.initial?[i] ?? ''),
  );

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < widget.labels.length; i++)
              TextField(
                controller: _controllers[i],
                decoration: InputDecoration(labelText: widget.labels[i]),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            _controllers.map((c) => c.text.trim()).toList(),
          ),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class M5UploadScreen extends StatefulWidget {
  const M5UploadScreen({super.key, required this.repo, required this.document});
  final M5Repository repo;
  final bool document;

  @override
  State<M5UploadScreen> createState() => _M5UploadScreenState();
}

class _M5UploadScreenState extends State<M5UploadScreen> {
  PlatformFile? selected;
  bool busy = false;
  String? error;

  Future<void> pick() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: widget.document
            ? ['pdf', 'jpg', 'jpeg', 'png']
            : ['jpg', 'jpeg', 'png', 'webp', 'mp4'],
        withData: true,
      );
      if (result != null && mounted) {
        setState(() => selected = result.files.single);
      }
    } catch (e) {
      if (mounted) setState(() => error = m5Error(e));
    }
  }

  Future<void> upload() async {
    final file = selected;
    if (file == null || busy) return;
    setState(() => busy = true);
    try {
      if (file.size > 50 * 1024 * 1024 || file.bytes == null) {
        throw Exception('Choose a file up to 50 MB');
      }
      await widget.repo.upload(
        document: widget.document,
        filename: file.name,
        contentType: mimeTypes[file.extension?.toLowerCase()]!,
        bytes: file.bytes!,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => error = m5Error(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.document ? 'P22 · Upload document' : 'P18 · Upload media',
      ),
    ),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Icon(Icons.cloud_upload_outlined, size: 64, color: AppColors.gold),
        const SizedBox(height: 16),
        Text(
          widget.document
              ? 'PDF, JPEG, PNG • up to 50 MB'
              : 'JPEG, PNG, WEBP, MP4 • up to 50 MB',
        ),
        OutlinedButton(
          onPressed: busy ? null : pick,
          child: const Text('Choose file'),
        ),
        if (selected != null) Text('${selected!.name} · ${selected!.size} bytes'),
        if (busy) const LinearProgressIndicator(),
        if (error != null)
          Text(error!, style: const TextStyle(color: AppColors.error)),
        FilledButton(
          onPressed: selected == null || busy ? null : upload,
          child: const Text('Upload and confirm'),
        ),
      ],
    ),
  );
}

class M5DetailScreen extends StatefulWidget {
  const M5DetailScreen({
    super.key,
    required this.repo,
    required this.kind,
    required this.id,
  });

  final M5Repository repo;
  final String kind;
  final String id;

  @override
  State<M5DetailScreen> createState() => _M5DetailScreenState();
}

class _M5DetailScreenState extends State<M5DetailScreen> {
  late Future<Map<String, dynamic>> future;
  bool busy = false;

  M5Repository get repo => widget.repo;
  String get kind => widget.kind;
  String get id => widget.id;

  @override
  void initState() {
    super.initState();
    future = repo.detail(kind, id);
  }

  Future<void> act(Future<void> Function() fn, {bool reload = true}) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await fn();
      if (reload && mounted) {
        final next = repo.detail(kind, id);
        setState(() {
          future = next;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(m5Error(e))),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> edit(Map<String, dynamic> row) async {
    final asset = kind == 'media' || kind == 'documents';
    final labels = kind == 'performance'
        ? ['Value', 'Unit', 'Notes']
        : ['Title', 'Description'];
    final initial = kind == 'performance'
        ? ['${row['value']}', '${row['unit']}', '${row['notes'] ?? ''}']
        : ['${row['title'] ?? ''}', '${row['description'] ?? ''}'];
    final data = await m5Form(
      context,
      kind == 'media' ? 'P20 · Edit media' : 'Edit record',
      labels,
      initial,
    );
    if (data == null) return;
    await act(() async {
      if (asset) {
        await repo.editAsset(kind, id, {
          'title': data[0],
          'description': data[1],
        });
      } else if (kind == 'achievements') {
        await repo.updateAchievement(id, {
          'title': data[0],
          'description': data[1],
        });
      } else {
        final value = double.tryParse(data[0]);
        if (value == null || !value.isFinite) {
          throw Exception('Invalid value');
        }
        await repo.updatePerformance(id, {
          'value': value,
          'unit': data[1],
          'notes': data[2],
        });
      }
    });
  }

  Future<void> remove() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete this record?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await act(() async {
      if (kind == 'performance') {
        await repo.deletePerformance(id);
      } else if (kind == 'achievements') {
        await repo.deleteAchievement(id);
      } else {
        await repo.deleteAsset(kind, id);
      }
      if (mounted) Navigator.pop(context);
    }, reload: false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        {
          'performance': 'Performance detail',
          'achievements': 'P13 · Achievement detail',
          'media': 'P19 · Media detail',
          'documents': 'P23 · Document detail',
          'verification': 'V04 · Verification detail',
        }[kind]!,
      ),
    ),
    body: FutureBuilder<Map<String, dynamic>>(
      future: future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) return Center(child: Text('${snap.error}'));
        final row = snap.data!;
        final asset = kind == 'media' || kind == 'documents';
        final verified = row['verification_status'] == 'verified';
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (busy) const LinearProgressIndicator(),
            Text(
              '${row['title'] ?? row['filename'] ?? row['metric_key'] ?? row['domain']}',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            for (final key in [
              'value',
              'unit',
              'sport_id',
              'recorded_at',
              'achieved_at',
              'description',
              'notes',
              'status',
              'scan_status',
              'verification_status',
              'decision_reason',
              'target_id',
              'size_bytes',
            ])
              if (row[key] != null)
                ListTile(
                  dense: true,
                  title: Text(key.replaceAll('_', ' ')),
                  subtitle: Text('${row[key]}'),
                ),
            if (asset && row['status'] == 'received')
              FilledButton(
                onPressed: busy
                    ? null
                    : () => act(() async {
                        await repo.confirmUpload(
                          document: kind == 'documents',
                          uploadId: id,
                        );
                      }),
                child: const Text('Retry confirmation'),
              ),
            if (asset && row['status'] == 'ready')
              FilledButton(
                onPressed: busy
                    ? null
                    : () => act(() async {
                        final nav = Navigator.of(context);
                        final url = await repo.assetUrl(kind, id);
                        if (kind == 'media') {
                          if (mounted) {
                            await nav.push(
                              MaterialPageRoute(
                                builder: (_) => M5Preview(
                                  url: url,
                                  mime: '${row['content_type']}',
                                ),
                              ),
                            );
                          }
                        } else {
                          if (!await launchUrl(
                            Uri.parse(url),
                            mode: LaunchMode.externalApplication,
                          )) {
                            throw Exception('Cannot open download');
                          }
                        }
                      }),
                child: Text(
                  kind == 'media' ? 'Play / view media' : 'Download document',
                ),
              ),
            if (kind == 'performance')
              OutlinedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => M5MetricHistory(
                      repo: repo,
                      metric: '${row['metric_key']}',
                      sport: '${row['sport_id']}',
                    ),
                  ),
                ),
                child: const Text('P11 · Metric history'),
              ),
            if (kind != 'verification' && !verified) ...[
              OutlinedButton(
                onPressed: busy ? null : () => edit(row),
                child: const Text('Edit'),
              ),
              TextButton(
                onPressed: busy ? null : remove,
                child: const Text('Delete'),
              ),
            ],
            if (kind == 'verification') ...[
              const Text('Status history'),
              for (final h in (row['history'] as List? ?? []))
                ListTile(
                  title: Text('${h['status']}'),
                  subtitle: Text('${h['at']} ${h['reason'] ?? ''}'),
                ),
              if (['needs_info', 'rejected'].contains(row['status']))
                FilledButton(
                  onPressed: () =>
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              M5VerificationForm(repo: repo, existing: row),
                        ),
                      ).then((_) {
                        if (mounted) {
                          final next = repo.detail(kind, id);
                          setState(() {
                            future = next;
                          });
                        }
                      }),
                  child: const Text('V05 · Resubmit'),
                ),
            ],
          ],
        );
      },
    ),
  );
}

class M5MetricHistory extends StatelessWidget {
  const M5MetricHistory({
    super.key,
    required this.repo,
    required this.metric,
    required this.sport,
  });
  final M5Repository repo;
  final String metric;
  final String sport;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('P11 · $metric history')),
    body: FutureBuilder<List<dynamic>>(
      future: repo.performance(metricKey: metric),
      builder: (c, s) {
        if (s.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (s.hasError) return Center(child: Text('${s.error}'));
        final rows = s.data!.where((r) => r['sport_id'] == sport).toList();
        return ListView(
          children: [
            for (final r in rows)
              ListTile(
                title: Text('${r['value']} ${r['unit']}'),
                subtitle: Text('${r['recorded_at']} · ${r['verification_status']}'),
              ),
          ],
        );
      },
    ),
  );
}

class M5Preview extends StatefulWidget {
  const M5Preview({super.key, required this.url, required this.mime});
  final String url;
  final String mime;

  @override
  State<M5Preview> createState() => _M5PreviewState();
}

class _M5PreviewState extends State<M5Preview> {
  VideoPlayerController? player;
  Future<void>? ready;

  @override
  void initState() {
    super.initState();
    if (widget.mime == 'video/mp4') {
      player = VideoPlayerController.networkUrl(Uri.parse(widget.url));
      ready = player!.initialize();
    }
  }

  @override
  void dispose() {
    player?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Media player')),
    body: Center(
      child: player == null
          ? Image.network(
              widget.url,
              errorBuilder: (_, _, _) => const Text('Could not load image'),
            )
          : FutureBuilder<void>(
              future: ready,
              builder: (c, s) {
                if (s.hasError) return Text('${s.error}');
                if (s.connectionState != ConnectionState.done) {
                  return const CircularProgressIndicator();
                }
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AspectRatio(
                      aspectRatio: player!.value.aspectRatio,
                      child: VideoPlayer(player!),
                    ),
                    IconButton(
                      icon: Icon(
                        player!.value.isPlaying ? Icons.pause : Icons.play_arrow,
                      ),
                      onPressed: () {
                        setState(() {
                          if (player!.value.isPlaying) {
                            player!.pause();
                          } else {
                            player!.play();
                          }
                        });
                      },
                    ),
                  ],
                );
              },
            ),
    ),
  );
}

class M5VerificationForm extends StatefulWidget {
  const M5VerificationForm({super.key, required this.repo, this.existing});
  final M5Repository repo;
  final Map<String, dynamic>? existing;

  @override
  State<M5VerificationForm> createState() => _M5VerificationFormState();
}

class _M5VerificationFormState extends State<M5VerificationForm> {
  String domain = 'identity';
  String? target;
  final note = TextEditingController();
  final selected = <String>{};
  late Future<List<List<dynamic>>> data;
  bool busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    final old = widget.existing;
    if (old != null) {
      domain = old['domain'] as String;
      target = old['target_id'] as String?;
      selected.addAll(List<String>.from(old['document_ids'] ?? []));
      note.text = '${old['note'] ?? ''}';
    }
    data = Future.wait([
      widget.repo.documents(),
      widget.repo.performance(),
      widget.repo.achievements(),
    ]);
  }

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    setState(() => busy = true);
    try {
      final body = {'document_ids': selected.toList(), 'note': note.text};
      if (widget.existing == null) {
        await widget.repo.requestVerification({
          ...body,
          'domain': domain,
          if (target != null) 'target_id': target,
        });
      } else {
        await widget.repo.resubmitVerification(
          widget.existing!['public_id'] as String,
          body,
        );
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => error = m5Error(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.existing == null ? 'V03 · Request verification' : 'V05 · Resubmit',
      ),
    ),
    body: FutureBuilder<List<List<dynamic>>>(
      future: data,
      builder: (c, s) {
        if (s.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (s.hasError) return Center(child: Text('${s.error}'));
        final docs = s.data![0].where((r) => r['status'] == 'ready').toList();
        final targets = domain == 'document'
            ? docs
            : domain == 'performance'
            ? s.data![1]
            : domain == 'achievement'
            ? s.data![2]
            : <dynamic>[];
        final requiresTarget = [
          'document',
          'performance',
          'achievement',
        ].contains(domain);
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text('V02 · Select verification domain'),
            DropdownButtonFormField<String>(
              initialValue: domain,
              items: [
                for (final d in [
                  'identity',
                  'sport_profile',
                  'performance',
                  'achievement',
                  'document',
                ])
                  DropdownMenuItem(
                    value: d,
                    child: Text(d.replaceAll('_', ' ')),
                  ),
              ],
              onChanged: widget.existing != null || busy
                  ? null
                  : (v) => setState(() {
                      domain = v!;
                      target = null;
                    }),
            ),
            if (requiresTarget)
              DropdownButtonFormField<String>(
                initialValue:
                    targets.any((r) => r['public_id'] == target) ? target : null,
                decoration: const InputDecoration(labelText: 'Target record'),
                items: [
                  for (final r in targets)
                    DropdownMenuItem(
                      value: r['public_id'] as String,
                      child: Text(
                        '${r['title'] ?? r['metric_key'] ?? r['filename']}',
                      ),
                    ),
                ],
                onChanged: widget.existing != null || busy
                    ? null
                    : (v) => setState(() => target = v),
              ),
            const SizedBox(height: 12),
            const Text('Attach confirmed documents'),
            if (docs.isEmpty)
              const Text('Upload a document in My Documents first.'),
            for (final d in docs)
              CheckboxListTile(
                value: selected.contains(d['public_id']),
                title: Text('${d['filename']}'),
                onChanged: busy
                    ? null
                    : (v) => setState(() {
                        if (v == true) {
                          selected.add(d['public_id'] as String);
                        } else {
                          selected.remove(d['public_id']);
                        }
                      }),
              ),
            TextField(
              controller: note,
              decoration: const InputDecoration(labelText: 'Note'),
              maxLines: 3,
            ),
            if (error != null)
              Text(error!, style: const TextStyle(color: AppColors.error)),
            if (busy) const LinearProgressIndicator(),
            FilledButton(
              onPressed: busy ||
                      (requiresTarget && target == null) ||
                      (domain != 'document' && selected.isEmpty)
                  ? null
                  : submit,
              child: const Text('Submit for review'),
            ),
          ],
        );
      },
    ),
  );
}
