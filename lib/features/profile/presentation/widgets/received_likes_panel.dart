import '../../../chat/presentation/widgets/start_chat_button.dart';
import 'like_notification_listener.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/providers/network_providers.dart';
import '../../../services/service_support.dart';
import '../../providers/discovery_activity_providers.dart';
import 'discovery_photo_header.dart';
import 'discovery_like_button.dart';

final _preview = FutureProvider.autoDispose.family<Uint8List, String>((
  ref,
  path,
) async {
  if (!RegExp(
    r'^/api/me/likes/received/[A-Za-z0-9_-]{22}/preview$',
  ).hasMatch(path))
    throw StateError('Invalid preview');
  final response = await ref
      .watch(dioProvider)
      .get<List<int>>(
        path.substring(4),
        options: Options(responseType: ResponseType.bytes),
      );
  return Uint8List.fromList(response.data!);
});

class ReceivedLikesPanel extends ConsumerStatefulWidget {
  const ReceivedLikesPanel({super.key});
  @override
  ConsumerState<ReceivedLikesPanel> createState() => _ReceivedLikesPanelState();
}

class _ReceivedLikesPanelState extends ConsumerState<ReceivedLikesPanel> {
  int skip = 0;
  bool sent = false;
  void refresh() => ref.invalidate(
    sent ? sentLikesProvider(skip) : receivedLikesProvider(skip),
  );
  String? seenBatch;
  bool reading = false, readFailed = false;
  Future<void> acknowledge(List<Map<String, dynamic>> references) async {
    if (!mounted || reading) return;
    reading = true;
    try {
      await ref.read(markLikesReadProvider)(references);
      seenBatch = jsonEncode(references);
      if (mounted && readFailed) setState(() => readFailed = false);
    } catch (_) {
      if (mounted) setState(() => readFailed = true);
    } finally {
      reading = false;
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const LikeCountsOverview(),
      Wrap(
        spacing: 8,
        children: [
          ChoiceChip(
            label: const Text('دریافتی'),
            selected: !sent,
            onSelected: (_) => setState(() {
              sent = false;
              skip = 0;
              readFailed = false;
            }),
          ),
          ChoiceChip(
            label: const Text('ارسالی'),
            selected: sent,
            onSelected: (_) => setState(() {
              sent = true;
              skip = 0;
              readFailed = false;
            }),
          ),
        ],
      ),
      const SizedBox(height: 12),
      ref
          .watch(sent ? sentLikesProvider(skip) : receivedLikesProvider(skip))
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => ServiceFailure(error: error, retry: refresh),
            data: (data) {
              final references = (data['readReferences'] as List? ?? [])
                  .cast<Map<String, dynamic>>();
              if (!sent &&
                  references.isNotEmpty &&
                  !reading &&
                  !readFailed &&
                  seenBatch != jsonEncode(references)) {
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => acknowledge(references),
                );
              }
              final full = sent || data['canViewFullProfile'] == true;
              final items = (data['items'] as List)
                  .cast<Map<String, dynamic>>();
              final total = data['totalCount'] as int;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (readFailed)
                    TextButton(
                      onPressed: () => acknowledge(references),
                      child: const Text('ثبت مشاهده؛ تلاش دوباره'),
                    ),
                  Text(
                    sent
                        ? 'تو $total نفر را پسندیده‌ای'
                        : '$total نفر تو را پسندیده‌اند',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  if (!full)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          children: [
                            const Icon(Icons.lock_outline, size: 32),
                            const Text(
                              'با پلن دارای قابلیت «چه کسی مرا لایک کرده» مشخصات کامل را ببین.',
                            ),
                            TextButton(
                              onPressed: () => context.push('/shop'),
                              child: const Text('مشاهده پلن‌های پلاس و پرو'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (items.isEmpty)
                    Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        sent
                            ? 'هنوز کسی را لایک نکرده‌ای.'
                            : 'هنوز لایکی دریافت نکرده‌ای.',
                      ),
                    ),
                  for (final item in items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: sent && item['profile'] == null
                          ? const Card(
                              child: ListTile(
                                title: Text('این پروفایل دیگر در دسترس نیست.'),
                              ),
                            )
                          : full && item['profile'] != null
                          ? _FullLike(item, sent: sent)
                          : Card(
                              child: ListTile(
                                leading: SizedBox(
                                  width: 48,
                                  height: 48,
                                  child: item['blurredPhotoUrl'] is String
                                      ? ref
                                            .watch(
                                              _preview(
                                                item['blurredPhotoUrl']
                                                    as String,
                                              ),
                                            )
                                            .when(
                                              data: (bytes) => ClipOval(
                                                child: Image.memory(
                                                  bytes,
                                                  fit: BoxFit.cover,
                                                ),
                                              ),
                                              loading: () => const Icon(
                                                Icons.person_outline,
                                              ),
                                              error: (_, _) => const Icon(
                                                Icons.lock_outline,
                                              ),
                                            )
                                      : const Icon(Icons.lock_outline),
                                ),
                                title: const Text('یک نفر تو را پسندیده'),
                                subtitle: const Text(
                                  'نمایش هویت با اشتراک دارای این قابلیت',
                                ),
                              ),
                            ),
                    ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: skip == 0
                            ? null
                            : () => setState(() => skip -= 20),
                        child: const Text('قبلی'),
                      ),
                      TextButton(
                        onPressed: skip + items.length >= total
                            ? null
                            : () => setState(() => skip += 20),
                        child: const Text('بعدی'),
                      ),
                    ],
                  ),
                  TextButton.icon(
                    onPressed: refresh,
                    icon: const Icon(Icons.refresh),
                    label: const Text('تازه‌سازی'),
                  ),
                ],
              );
            },
          ),
    ],
  );
}

class _FullLike extends StatelessWidget {
  const _FullLike(this.item, {this.sent = false});
  final bool sent;
  final Map<String, dynamic> item;
  @override
  Widget build(BuildContext context) {
    final p = (item['profile'] as Map).cast<String, dynamic>();
    final matched = item['isMatched'] == true;
    final view = <String, dynamic>{
      ...p,
      'displayName': p['nickName'] ?? p['firstName'],
      'photoPublicIds': item['photoPublicIds'] ?? <String>[],
    };
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DiscoveryPhotoHeader(profile: view, onWhy: () {}, similarity: null),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (p['bio'] is String) Text(p['bio'] as String),
                if (p['job'] is String) Text(p['job'] as String),
                if (matched)
                  const Chip(
                    avatar: Icon(Icons.favorite),
                    label: Text('علاقه دوطرفه'),
                  ),
                DiscoveryLikeButton(
                  profileId: p['publicId'] as String,
                  initiallyLiked: sent || matched,
                ),
                StartChatButton(
                  peerId: p['publicId'] as String,
                  matched: matched,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
