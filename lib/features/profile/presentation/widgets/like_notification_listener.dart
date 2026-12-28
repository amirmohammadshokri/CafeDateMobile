import '../../domain/like_notification_state.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../services/service_support.dart';
import '../../providers/discovery_activity_providers.dart';

class LikeNotificationListener extends ConsumerStatefulWidget {
  const LikeNotificationListener({
    super.key,
    required this.child,
    required this.enabled,
    required this.viewingLikes,
    required this.onOpenLikes,
  });
  final Widget child;
  final bool enabled, viewingLikes;
  final VoidCallback onOpenLikes;
  @override
  ConsumerState<LikeNotificationListener> createState() =>
      _LikeNotificationListenerState();
}

class _LikeNotificationListenerState
    extends ConsumerState<LikeNotificationListener>
    with WidgetsBindingObserver {
  Timer? timer;
  int? previousUnread;
  String? previousLatest, account;
  bool get foreground =>
      WidgetsBinding.instance.lifecycleState == null ||
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  void refresh() {
    if (mounted && widget.enabled && foreground)
      ref.invalidate(receivedLikeCountProvider);
  }

  void syncTimer() {
    if (widget.enabled) {
      timer ??= Timer.periodic(const Duration(seconds: 15), (_) => refresh());
    } else {
      timer?.cancel();
      timer = null;
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    syncTimer();
  }

  @override
  void didUpdateWidget(covariant LikeNotificationListener old) {
    super.didUpdateWidget(old);
    syncTimer();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(
      authControllerProvider.select(
        (state) => state.asData?.value.user?.publicId,
      ),
    );
    if (current != account) {
      account = current;
      previousUnread = null;
      previousLatest = null;
    }
    if (widget.enabled)
      ref.listen(receivedLikeCountProvider, (previous, next) {
        final value = next.asData?.value;
        if (value == null) return;
        final unread = value['unreadCount'] as int? ?? 0;
        final latest = value['latestUnreadAt'] as String?;
        final newLike = hasNewUnreadLikes(
          unread: unread,
          previousUnread: previousUnread,
          latest: latest,
          previousLatest: previousLatest,
        );
        previousUnread = unread;
        previousLatest = latest;
        if (newLike && foreground) {
          ref.invalidate(receivedLikesProvider);
          if (!widget.viewingLikes)
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  '${formatPersianNumber(unread)} لایک خوانده‌نشده داری؛ کسی تو را پسندیده است.',
                ),
                action: SnackBarAction(
                  label: 'دیدن لایک‌ها',
                  onPressed: widget.onOpenLikes,
                ),
              ),
            );
        }
      });
    return widget.child;
  }
}

class LikeReceivedBadge extends ConsumerWidget {
  const LikeReceivedBadge({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count =
        ref.watch(receivedLikeCountProvider).asData?.value['totalCount']
            as int? ??
        0;
    return Badge(
      isLabelVisible: count > 0,
      label: Text(count > 99 ? '۹۹+' : formatPersianNumber(count)),
      child: child,
    );
  }
}

class LikeCountsOverview extends ConsumerWidget {
  const LikeCountsOverview({super.key, this.received});
  final int? received;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(receivedLikeCountProvider).asData?.value;
    return Wrap(
      spacing: 8,
      children: [
        Chip(
          avatar: const Icon(Icons.favorite_border, size: 18),
          label: Text(
            'دریافتی: ${formatPersianNumber(value?['totalCount'] ?? received ?? 0)}',
          ),
        ),
        Chip(
          avatar: const Icon(Icons.outbound_outlined, size: 18),
          label: Text(
            'ارسالی: ${value == null ? '…' : formatPersianNumber(value['sentCount'] ?? 0)}',
          ),
        ),
      ],
    );
  }
}
