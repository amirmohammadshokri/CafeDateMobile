import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/network/error_mapping/map_exception.dart';
import '../../providers/photo_providers.dart';

class PhotoGallery extends ConsumerStatefulWidget {
  const PhotoGallery({super.key, required this.category});
  final String category;
  @override
  ConsumerState<PhotoGallery> createState() => _PhotoGalleryState();
}

class _PhotoGalleryState extends ConsumerState<PhotoGallery> {
  bool busy = false;
  String? failure;
  Future<void> add() async {
    if (busy) return;
    setState(() {
      busy = true;
      failure = null;
    });
    final repository = ref.read(photoRepositoryProvider);
    try {
      final files = await ImagePicker().pickMultiImage();
      if (!mounted) return;
      for (final file in files) {
        await repository.upload(widget.category, file);
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          failure = error is FormatException
              ? error.message
              : mapException(error).message;
        });
      }
    } finally {
      if (mounted) {
        ref.invalidate(photosProvider(widget.category));
        setState(() => busy = false);
      }
    }
  }

  Future<void> remove(String publicId) async {
    setState(() {
      busy = true;
      failure = null;
    });
    try {
      await ref.read(photoRepositoryProvider).delete(publicId);
    } catch (error) {
      if (mounted) setState(() => failure = mapException(error).message);
    } finally {
      if (mounted) {
        ref.invalidate(photosProvider(widget.category));
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          const Text(
            'تصاویر',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          const Text(
            'افزودن و حذف عکس‌ها بلافاصله ذخیره می‌شود.',
            style: TextStyle(fontSize: 12),
          ),
          if (busy) const LinearProgressIndicator(),
          if (failure != null)
            Text(
              failure!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ref
              .watch(photosProvider(widget.category))
              .when(
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => TextButton(
                  onPressed: () =>
                      ref.invalidate(photosProvider(widget.category)),
                  child: const Text('دریافت تصاویر ناموفق بود؛ تلاش دوباره'),
                ),
                data: (items) => GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: .85,
                  ),
                  itemCount: items.length + 1,
                  itemBuilder: (_, index) => index == items.length
                      ? Material(
                          color: Theme.of(
                            context,
                          ).colorScheme.primary.withValues(alpha: .08),
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: busy ? null : add,
                            child: Container(
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.primary.withValues(alpha: .4),
                                ),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_a_photo_outlined, size: 32),
                                  SizedBox(height: 12),
                                  Text('افزودن عکس'),
                                ],
                              ),
                            ),
                          ),
                        )
                      : _PhotoTile(
                          key: ValueKey(items[index].publicId),
                          publicId: items[index].publicId,
                          onDelete: busy
                              ? null
                              : () => remove(items[index].publicId),
                        ),
                ),
              ),
          OutlinedButton.icon(
            onPressed: busy ? null : add,
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: Text(busy ? 'در حال انجام...' : 'انتخاب و افزودن چند عکس'),
          ),
        ],
      ),
    ),
  );
}

class _PhotoTile extends ConsumerWidget {
  const _PhotoTile({super.key, required this.publicId, required this.onDelete});
  final String publicId;
  final VoidCallback? onDelete;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Stack(
    fit: StackFit.expand,
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: ref
            .watch(photoBytesProvider(publicId))
            .when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => IconButton(
                onPressed: () => ref.invalidate(photoBytesProvider(publicId)),
                icon: const Icon(Icons.refresh),
                tooltip: 'دریافت مجدد عکس',
              ),
              data: (bytes) => InkWell(
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (context) => Dialog(
                    child: Stack(
                      children: [
                        InteractiveViewer(
                          child: Image.memory(bytes, fit: BoxFit.contain),
                        ),
                        Positioned(
                          top: 0,
                          right: 0,
                          child: IconButton.filledTonal(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.close),
                            tooltip: 'بستن',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                child: Image.memory(bytes, fit: BoxFit.cover, cacheWidth: 350),
              ),
            ),
      ),
      Positioned(
        top: 0,
        right: 0,
        child: IconButton.filledTonal(
          tooltip: 'حذف تصویر',
          onPressed: onDelete,
          icon: const Icon(Icons.delete_outline),
        ),
      ),
    ],
  );
}
