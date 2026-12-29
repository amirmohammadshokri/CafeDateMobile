import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/error_mapping/map_exception.dart';
import '../../../services/service_support.dart';
import '../../data/models/chat_models.dart';
import '../../providers/chat_providers.dart';

class ChatSettingsPage extends ConsumerStatefulWidget {
  const ChatSettingsPage({super.key});

  @override
  ConsumerState<ChatSettingsPage> createState() => _ChatSettingsPageState();
}

class _ChatSettingsPageState extends ConsumerState<ChatSettingsPage> {
  ChatJson? _credits;
  ChatJson? _visibility;
  List<ChatJson> _packages = [];
  List<ChatJson> _blocks = [];
  Object? _error;
  bool _busy = false;
  bool _moreBlocks = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() => _run(() async {
    final repository = ref.read(chatRepositoryProvider);
    final (credits, visibility, packages, blocks) = await (
      repository.credits(),
      repository.visibility(),
      repository.packages(),
      repository.blocks(),
    ).wait;
    if (!mounted) return;
    setState(() {
      _credits = credits;
      _visibility = visibility;
      _packages = packages;
      _blocks = blocks;
      _moreBlocks = blocks.length == 20;
    });
  });

  Future<void> _run(Future<void> Function() task) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await task();
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setInvisible(bool value) => _run(() async {
    final visibility = await ref
        .read(chatRepositoryProvider)
        .visibility(enabled: value);
    if (mounted) setState(() => _visibility = visibility);
  });

  Future<void> _unblock(String id) => _run(() async {
    await ref.read(chatRepositoryProvider).block(id, false);
    if (mounted)
      setState(() => _blocks.removeWhere((block) => block['target'] == id));
  });

  Future<void> _loadMoreBlocks() => _run(() async {
    final next = await ref
        .read(chatRepositoryProvider)
        .blocks(skip: _blocks.length);
    if (!mounted) return;
    setState(() {
      _blocks.addAll(next);
      _moreBlocks = next.length == 20;
    });
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('تنظیمات گفتگو')),
    body: RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          if (_busy) const LinearProgressIndicator(),
          if (_error case final error?)
            if (_credits == null)
              ServiceFailure(error: error, retry: _load)
            else
              Text(mapException(error).message),
          if (_credits case final credits?)
            ListTile(
              leading: const Icon(Icons.chat_outlined),
              title: const Text('اعتبار درخواست گفتگو'),
              subtitle: Text(
                'هدیه: ${formatPersianNumber(credits['gift'])} · خریداری‌شده: ${formatPersianNumber(credits['purchased'])}',
              ),
            ),
          if (_visibility case final visibility?)
            SwitchListTile(
              title: const Text('حالت نامرئی'),
              subtitle: Text(
                visibility['effective'] == true
                    ? 'وضعیت آنلاین شما نمایش داده نمی‌شود.'
                    : visibility['frozenAt'] != null
                    ? 'این گزینه تا زمان داشتن پلن واجد شرایط غیرفعال است.'
                    : 'در صورت داشتن پلن واجد شرایط، وضعیت آنلاین پنهان می‌شود.',
              ),
              value: visibility['selected'] == true,
              onChanged: _busy ? null : _setInvisible,
            ),
          if (_packages.isNotEmpty) ...[
            const Divider(),
            const ListTile(title: Text('بسته‌های گفتگو')),
            for (final item in _packages)
              ListTile(
                title: Text(item['title'] as String),
                subtitle: Text(
                  '${formatPersianNumber(item['count'])} اعتبار · ${formatPersianNumber(item['priceInTomans'])} تومان',
                ),
              ),
          ],
          if (_credits != null) ...[
            const Divider(),
            const ListTile(title: Text('کاربران مسدودشده')),
            if (_blocks.isEmpty)
              const ListTile(subtitle: Text('کاربر مسدودشده‌ای ندارید.')),
            for (final block in _blocks)
              ListTile(
                leading: const Icon(Icons.block),
                title: Text(block['target'] as String),
                trailing: TextButton(
                  onPressed: _busy
                      ? null
                      : () => _unblock(block['target'] as String),
                  child: const Text('رفع مسدودی'),
                ),
              ),
            if (_moreBlocks)
              TextButton(
                onPressed: _busy ? null : _loadMoreBlocks,
                child: const Text('نمایش موارد بیشتر'),
              ),
          ],
        ],
      ),
    ),
  );
}
