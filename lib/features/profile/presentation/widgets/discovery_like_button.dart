import 'package:dio/dio.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../providers/discovery_activity_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/providers/network_providers.dart';
import '../../../../core/network/error_mapping/map_exception.dart';
import '../../../services/service_support.dart';

final sendDiscoveryLikeProvider =
    Provider<Future<bool> Function(String, String)>(
      (ref) => (target, requestId) async {
        final response = await ref
            .read(dioProvider)
            .post<Map<String, dynamic>>(
              '/explore/$target/like',
              data: {'requestId': requestId},
            );
        return response.data?['isMatched'] == true;
      },
    );

class DiscoveryLikeButton extends ConsumerStatefulWidget {
  const DiscoveryLikeButton({
    super.key,
    required this.profileId,
    this.initiallyLiked = false,
  });
  final String profileId;
  final bool initiallyLiked;
  @override
  ConsumerState<DiscoveryLikeButton> createState() =>
      _DiscoveryLikeButtonState();
}

class _DiscoveryLikeButtonState extends ConsumerState<DiscoveryLikeButton> {
  late bool liked = widget.initiallyLiked;
  bool busy = false;
  final requestId =
      createRequestId(); // Same ID on retries; never spends the quota twice.
  Future<void> like() async {
    if (busy || liked) return;
    setState(() => busy = true);
    try {
      final matched = await ref.read(sendDiscoveryLikeProvider)(
        widget.profileId,
        requestId,
      );
      if (!mounted) return;
      setState(() => liked = true);
      ref.invalidate(discoveryUsageProvider);
      ref.invalidate(receivedLikeCountProvider);
      ref.invalidate(receivedLikesProvider);
      ref.invalidate(sentLikesProvider);
      showServiceMessage(
        context,
        matched ? 'علاقه دوطرفه شد؛ شما مچ شدید!' : 'لایک ثبت شد.',
      );
    } catch (error) {
      if (mounted) {
        if (error is DioException && error.response?.statusCode == 429) {
          ref.invalidate(discoveryUsageProvider);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(
                'سهمیه لایک تمام شده؛ برای لایک بیشتر پلن را ارتقا بده.',
              ),
              action: SnackBarAction(
                label: 'پلن‌ها',
                onPressed: () => context.push('/shop'),
              ),
            ),
          );
        } else {
          showServiceMessage(context, mapException(error).message);
        }
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerEnd,
    child: SizedBox.square(
      dimension: 60,
      child: IconButton.filledTonal(
        tooltip: busy
            ? 'در حال ثبت…'
            : liked
            ? 'لایک شده'
            : 'لایک',
        onPressed: busy || liked ? null : like,
        style: IconButton.styleFrom(
          shape: const CircleBorder(),
          backgroundColor: CafeColors.elevated,
          foregroundColor: CafeColors.accent,
          disabledBackgroundColor: liked
              ? CafeColors.accent
              : CafeColors.elevated,
          disabledForegroundColor: liked ? Colors.white : CafeColors.muted,
          side: const BorderSide(color: CafeColors.accent),
        ),
        icon: busy
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(liked ? Icons.favorite : Icons.favorite_border, size: 30),
      ),
    ),
  );
}
