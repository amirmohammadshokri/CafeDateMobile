import '../../../../app/theme/app_theme.dart';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/providers/network_providers.dart';

final _venuePhotoProvider = FutureProvider.autoDispose
    .family<Uint8List, ({String place, String photo})>((ref, key) async {
      final response = await ref
          .watch(dioProvider)
          .get<List<int>>(
            '/appointment-places/${Uri.encodeComponent(key.place)}/photos/${Uri.encodeComponent(key.photo)}',
            options: Options(responseType: ResponseType.bytes),
          );
      return Uint8List.fromList(response.data!);
    });

class VenuePhotos extends StatefulWidget {
  const VenuePhotos({
    super.key,
    required this.placePublicId,
    required this.photos,
    this.fullscreen = false,
    this.initialPage = 0,
  });
  final String placePublicId;
  final List<String> photos;
  final bool fullscreen;
  final int initialPage;
  @override
  State<VenuePhotos> createState() => _VenuePhotosState();
}

class _VenuePhotosState extends State<VenuePhotos> {
  late final controller = PageController(initialPage: widget.initialPage);
  late int current = widget.initialPage;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: widget.fullscreen ? double.infinity : 210,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (widget.photos.isEmpty)
            const ColoredBox(
              color: CafeColors.elevated,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.storefront_outlined, size: 44),
                    SizedBox(height: 8),
                    Text('هنوز تصویری برای این مکان ثبت نشده'),
                  ],
                ),
              ),
            ),
          if (widget.photos.isNotEmpty)
            PageView.builder(
              controller: controller,
              itemCount: widget.photos.length,
              onPageChanged: (value) => setState(() => current = value),
              itemBuilder: (context, index) => GestureDetector(
                onTap: widget.fullscreen
                    ? null
                    : () => showDialog<void>(
                        context: context,
                        builder: (context) => Dialog.fullscreen(
                          child: Scaffold(
                            appBar: AppBar(title: const Text('تصاویر مکان')),
                            body: VenuePhotos(
                              placePublicId: widget.placePublicId,
                              photos: widget.photos,
                              fullscreen: true,
                              initialPage: index,
                            ),
                          ),
                        ),
                      ),
                child: _VenueImage(
                  place: widget.placePublicId,
                  photo: widget.photos[index],
                  fullscreen: widget.fullscreen,
                ),
              ),
            ),
          if (widget.photos.length > 1)
            Positioned(
              bottom: 10,
              left: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${current + 1} / ${widget.photos.length}',
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class _VenueImage extends ConsumerWidget {
  const _VenueImage({
    required this.place,
    required this.photo,
    required this.fullscreen,
  });
  final String place, photo;
  final bool fullscreen;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (place: place, photo: photo);
    return ref
        .watch(_venuePhotoProvider(key))
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: TextButton.icon(
              onPressed: () => ref.invalidate(_venuePhotoProvider(key)),
              icon: const Icon(Icons.refresh),
              label: const Text('دریافت تصویر؛ تلاش دوباره'),
            ),
          ),
          data: (bytes) {
            final image = Image.memory(
              bytes,
              fit: fullscreen ? BoxFit.contain : BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              cacheWidth: fullscreen ? 1600 : 900,
              errorBuilder: (_, _, _) =>
                  const Center(child: Icon(Icons.broken_image_outlined)),
            );
            return fullscreen ? InteractiveViewer(child: image) : image;
          },
        );
  }
}
