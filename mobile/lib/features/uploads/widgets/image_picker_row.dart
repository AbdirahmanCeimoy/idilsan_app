import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/api/providers.dart';
import '../../../core/app/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/idilsan_theme.dart';

/// Horizontal strip of image thumbnails with an "Add photo" tile at the end.
/// Picks from gallery, uploads immediately, calls [onChanged] with the
/// current list of public URLs so the parent form can submit them.
///
/// Keeps [initialUrls] as the starting value; new uploads append.
class ImagePickerRow extends ConsumerStatefulWidget {
  final List<String> initialUrls;
  final ValueChanged<List<String>> onChanged;
  final int max;

  const ImagePickerRow({
    super.key,
    required this.initialUrls,
    required this.onChanged,
    this.max = 6,
  });

  @override
  ConsumerState<ImagePickerRow> createState() => _ImagePickerRowState();
}

class _ImagePickerRowState extends ConsumerState<ImagePickerRow> {
  late List<String> _urls;
  bool _uploading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _urls = List.of(widget.initialUrls);
  }

  Future<void> _pick() async {
    if (_urls.length >= widget.max) return;
    setState(() => _error = null);
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 2048,
      );
      if (picked == null) return;
      setState(() => _uploading = true);
      final repo = ref.read(uploadRepoProvider);
      String url;
      if (kIsWeb) {
        final bytes = await picked.readAsBytes();
        url = await repo.uploadOne(
          bytes: bytes,
          filename: picked.name,
        );
      } else {
        url = await repo.uploadOne(path: picked.path, filename: picked.name);
      }
      setState(() {
        _urls = [..._urls, url];
        _uploading = false;
      });
      widget.onChanged(_urls);
    } catch (e) {
      setState(() {
        _error = '$e';
        _uploading = false;
      });
    }
  }

  void _remove(int i) {
    setState(() => _urls = [..._urls]..removeAt(i));
    widget.onChanged(_urls);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final canAdd = _urls.length < widget.max;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.t('photosLabel'),
            style: AppTextStyles.labelLarge.copyWith(
              fontSize: 13,
              color: c.textSecondary,
            )),
        const SizedBox(height: 6),
        SizedBox(
          height: 96,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (int i = 0; i < _urls.length; i++)
                _Thumb(
                  url: _urls[i],
                  onRemove: () => _remove(i),
                ),
              if (canAdd)
                _AddTile(
                  onTap: _uploading ? null : _pick,
                  uploading: _uploading,
                ),
            ],
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.error_outline, size: 14, color: c.error),
              const SizedBox(width: 6),
              Expanded(
                child: Text(_error!,
                    style: AppTextStyles.caption.copyWith(color: c.error)),
              ),
            ],
          ),
        ],
        const SizedBox(height: 4),
        Text(
          context.t('photosHint').replaceFirst('{n}', '${widget.max}'),
          style: AppTextStyles.caption.copyWith(color: c.textSecondary),
        ),
      ],
    );
  }
}

// ──────────────────────────────────────────────────────────────

class _Thumb extends StatelessWidget {
  final String url;
  final VoidCallback onRemove;
  const _Thumb({required this.url, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Stack(
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: c.primarySoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
              image: DecorationImage(
                image: NetworkImage(url),
                fit: BoxFit.cover,
                onError: (_, __) {},
              ),
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: Material(
              color: Colors.black.withValues(alpha: 0.55),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onRemove,
                child: const SizedBox(
                  width: 24,
                  height: 24,
                  child: Icon(Icons.close_rounded,
                      size: 14, color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  final VoidCallback? onTap;
  final bool uploading;
  const _AddTile({required this.onTap, required this.uploading});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        width: 96,
        height: 96,
        decoration: BoxDecoration(
          color: c.primarySoft,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: c.primary.withValues(alpha: 0.4),
            style: BorderStyle.solid,
            width: 1,
          ),
        ),
        alignment: Alignment.center,
        child: uploading
            ? SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(c.primary),
                ),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_a_photo_outlined,
                      color: c.primary, size: 22),
                  const SizedBox(height: 4),
                  Text(context.t('addPhoto'),
                      style: AppTextStyles.caption.copyWith(
                        color: c.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 10,
                      )),
                ],
              ),
      ),
    );
  }
}
