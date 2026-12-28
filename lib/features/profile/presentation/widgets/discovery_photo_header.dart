import '../../../../shared/presentation/widgets/approximate_distance.dart';
import '../../../../shared/presentation/widgets/subscription_badge.dart';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/providers/network_providers.dart';
import '../../../../app/theme/app_theme.dart';

final _discoveryPhoto = FutureProvider.autoDispose
    .family<Uint8List, ({String profile, String photo})>((ref, key) async {
      final response = await ref
          .watch(dioProvider)
          .get<List<int>>(
            '/me/profile/discovery/${Uri.encodeComponent(key.profile)}/photos/${Uri.encodeComponent(key.photo)}',
            options: Options(responseType: ResponseType.bytes),
          );
      return Uint8List.fromList(response.data!);
    });
String _fa(Object value) => value.toString().replaceAllMapped(
  RegExp(r'[0-9]'),
  (m) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(m[0]!)],
);

class DiscoveryPhotoHeader extends ConsumerStatefulWidget {
  const DiscoveryPhotoHeader({
    super.key,
    required this.profile,
    required this.onWhy,
    this.similarity,
  });
  final Map<String, dynamic> profile;
  final int? similarity;
  final VoidCallback onWhy;
  @override
  ConsumerState<DiscoveryPhotoHeader> createState() =>
      _DiscoveryPhotoHeaderState();
}

class _DiscoveryPhotoHeaderState extends ConsumerState<DiscoveryPhotoHeader> {
  int current = 0;
  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    final photos = (p['photoPublicIds'] as List? ?? []).cast<String>();
    return SizedBox(
      height: (MediaQuery.sizeOf(context).width / .92).clamp(390.0, 620.0),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (photos.isEmpty)
            const ColoredBox(
              color: CafeColors.elevated,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.person_outline,
                      size: 90,
                      color: CafeColors.muted,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'تصویری ثبت نشده',
                      style: TextStyle(color: CafeColors.muted),
                    ),
                  ],
                ),
              ),
            ),
          if (photos.isNotEmpty)
            PageView.builder(
              itemCount: photos.length,
              onPageChanged: (i) => setState(() => current = i),
              itemBuilder: (context, i) => ref
                  .watch(
                    _discoveryPhoto((
                      profile: p['publicId'] as String,
                      photo: photos[i],
                    )),
                  )
                  .when(
                    loading: () => const ColoredBox(
                      color: CafeColors.elevated,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (_, _) => ColoredBox(
                      color: CafeColors.elevated,
                      child: Center(
                        child: TextButton.icon(
                          onPressed: () => ref.invalidate(
                            _discoveryPhoto((
                              profile: p['publicId'] as String,
                              photo: photos[i],
                            )),
                          ),
                          icon: const Icon(Icons.refresh),
                          label: const Text('دریافت عکس؛ تلاش دوباره'),
                        ),
                      ),
                    ),
                    data: (bytes) => Image.memory(
                      bytes,
                      fit: BoxFit.cover,
                      cacheWidth: 1000,
                    ),
                  ),
            ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 190,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xee100c15)],
                  ),
                ),
              ),
            ),
          ),
          if (widget.similarity != null)
            Positioned(
              top: 16,
              right: 16,
              child: InkWell(
                onTap: widget.onWhy,
                borderRadius: BorderRadius.circular(30),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xee4a1427),
                    border: Border.all(color: CafeColors.accent),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.auto_awesome,
                        color: Colors.amber,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${_fa(widget.similarity!)}٪ هم‌سلیقگی',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Positioned(
            top: 14,
            left: 12,
            child: IconButton.filledTonal(
              onPressed: widget.onWhy,
              tooltip: 'درباره این پیشنهاد',
              icon: const Icon(Icons.more_vert),
            ),
          ),
          Positioned(
            right: 22,
            left: 22,
            bottom: 22,
            child: IgnorePointer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if ((p['subscriptionPlanCode'] as int? ?? 1) > 1) ...[
                    SubscriptionBadge(
                      planCode: p['subscriptionPlanCode'] as int,
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (p['distanceKm'] is num)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: ApproximateDistance(
                        km: p['distanceKm'] as num,
                        beyond: p['isBeyondRadius'] == true,
                      ),
                    ),
                  Text(
                    '${p['displayName']}، ${_fa(p['age'] ?? '')}',
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (p['cityName'] != null)
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on,
                          color: CafeColors.accent,
                          size: 20,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            [
                              p['provinceName'],
                              p['cityName'],
                            ].whereType<String>().toSet().join('، '),
                            style: const TextStyle(
                              fontSize: 15,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  if (photos.length > 1) ...[
                    const SizedBox(height: 12),
                    Text(
                      '${_fa(current + 1)} / ${_fa(photos.length)} • برای عکس‌های دیگر ورق بزنید',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
