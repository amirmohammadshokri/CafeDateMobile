import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../services/service_support.dart';
import '../../data/models/chat_models.dart';
import '../../providers/chat_providers.dart';
import '../widgets/start_chat_button.dart';

enum _InboxTab { conversations, requests, matches }

class ChatInboxPage extends ConsumerStatefulWidget {
  const ChatInboxPage({super.key});

  @override
  ConsumerState<ChatInboxPage> createState() => _ChatInboxPageState();
}

class _ChatInboxPageState extends ConsumerState<ChatInboxPage> {
  _InboxTab _tab = _InboxTab.conversations;
  List<ChatThread> _threads = [];
  List<ChatPeer> _matches = [];
  final _delivered = <String, int>{};
  int _nextSkip = 0;
  int _generation = 0;
  bool _hasMore = false;
  bool _loading = false;
  bool _refreshAgain = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  void _select(_InboxTab tab) {
    if (_tab == tab) return;
    setState(() {
      _tab = tab;
      _generation++;
      _threads = [];
      _matches = [];
      _hasMore = false;
      _nextSkip = 0;
      _loading = false;
      _error = null;
    });
    unawaited(_load());
  }

  Future<void> _load({bool more = false}) async {
    if (_loading) {
      if (!more) _refreshAgain = true;
      return;
    }
    final generation = _generation;
    final tab = _tab;
    final offset = more ? _nextSkip : 0;
    setState(() => _loading = true);
    final repository = ref.read(chatRepositoryProvider);
    try {
      if (tab == _InboxTab.matches) {
        final batch = await repository.matches(skip: offset);
        if (!mounted || generation != _generation) return;
        setState(() {
          _matches = [if (more) ..._matches, ...batch.peers];
          _nextSkip = batch.nextSkip;
          _hasMore = batch.hasMore;
          _error = null;
        });
      } else {
        final batch = await repository.threads(
          requests: tab == _InboxTab.requests,
          skip: offset,
        );
        if (!mounted || generation != _generation) return;
        final combined = {
          if (more)
            for (final thread in _threads) thread.id: thread,
          for (final thread in batch) thread.id: thread,
        };
        setState(() {
          _threads = combined.values.toList();
          _nextSkip = offset + batch.length;
          _hasMore = batch.length == 20;
          _error = null;
        });
        for (final thread in batch) {
          if (thread.unread > 0 &&
              !thread.restricted &&
              thread.lastSequence > (_delivered[thread.id] ?? 0)) {
            _delivered[thread.id] = thread.lastSequence;
            unawaited(_acknowledge(thread));
          }
        }
      }
    } catch (error) {
      if (mounted && generation == _generation) setState(() => _error = error);
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
        if (_refreshAgain) {
          _refreshAgain = false;
          unawaited(_load());
        }
      }
    }
  }

  Future<void> _acknowledge(ChatThread thread) async {
    try {
      await ref
          .read(chatRepositoryProvider)
          .acknowledge(thread.id, thread.lastSequence, read: false);
    } catch (_) {
      if (_delivered[thread.id] == thread.lastSequence) {
        _delivered.remove(thread.id);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(chatEventsProvider, (_, next) {
      if (next.asData?.value case final event? when event.activity == null) {
        if (_tab != _InboxTab.matches) unawaited(_load());
      }
    });
    final empty = _tab == _InboxTab.matches
        ? _matches.isEmpty
        : _threads.isEmpty;
    return Scaffold(
      appBar: AppBar(
        title: const Text('گفتگوها'),
        actions: [
          IconButton(
            tooltip: 'تنظیمات و اعتبار گفتگو',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/chat/settings'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: SegmentedButton<_InboxTab>(
              segments: const [
                ButtonSegment(
                  value: _InboxTab.conversations,
                  label: Text('گفتگوها'),
                ),
                ButtonSegment(
                  value: _InboxTab.requests,
                  label: Text('درخواست‌ها'),
                ),
                ButtonSegment(value: _InboxTab.matches, label: Text('مچ‌ها')),
              ],
              selected: {_tab},
              onSelectionChanged: (tabs) => _select(tabs.single),
              showSelectedIcon: false,
            ),
          ),
          if (_loading) const LinearProgressIndicator(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  if (_error case final error?)
                    ServiceFailure(error: error, retry: _load),
                  if (empty && !_loading && _error == null)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(switch (_tab) {
                        _InboxTab.conversations =>
                          'برای شروع گفتگو، یکی از مچ‌ها را انتخاب کنید.',
                        _InboxTab.requests => 'درخواست گفتگوی تازه‌ای ندارید.',
                        _InboxTab.matches =>
                          'هنوز علاقهٔ دوطرفه‌ای ثبت نشده است.',
                      }, textAlign: TextAlign.center),
                    ),
                  for (final thread in _threads)
                    ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.person_outline),
                      ),
                      title: Text(thread.title),
                      subtitle: Text(
                        thread.restricted
                            ? 'گفتگو در دسترس نیست'
                            : thread.state == 'Pending'
                            ? 'در انتظار پذیرش'
                            : thread.state == 'Rejected'
                            ? 'درخواست پذیرفته نشد'
                            : thread.muted
                            ? 'بی‌صدا'
                            : 'گفتگوی فعال',
                      ),
                      trailing: thread.unread > 0
                          ? Badge(
                              label: Text(formatPersianNumber(thread.unread)),
                            )
                          : null,
                      onTap: () async {
                        await context.push('/chat/thread/${thread.id}');
                        if (mounted) await _load();
                      },
                    ),
                  for (final match in _matches)
                    ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.favorite_outline),
                      ),
                      title: Text(match.name),
                      trailing: StartChatButton(
                        peerId: match.id,
                        matched: true,
                      ),
                    ),
                  if (_hasMore)
                    TextButton(
                      onPressed: _loading ? null : () => _load(more: true),
                      child: const Text('نمایش موارد بیشتر'),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
