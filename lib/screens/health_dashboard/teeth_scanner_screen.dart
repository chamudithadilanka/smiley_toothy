import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../l10n/localization_service.dart';
import 'health_ui.dart';

class TeethScannerScreen extends StatefulWidget {
  const TeethScannerScreen({super.key, this.picker});
  final ImagePicker? picker;
  @override
  State<TeethScannerScreen> createState() => _TeethScannerScreenState();
}

class _TeethScannerScreenState extends State<TeethScannerScreen> {
  final photos = <({Uint8List bytes, int brightness})>[];
  bool picking = false;

  // Sample the actual photo, never infer a dental condition from its pixels.
  Future<int> _brightness(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: 64,
      targetHeight: 64,
    );
    try {
      final image = (await codec.getNextFrame()).image;
      try {
        final data =
            (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        double sum = 0;
        for (int i = 0; i < data.lengthInBytes; i += 4) {
          sum +=
              .2126 * data.getUint8(i) +
              .7152 * data.getUint8(i + 1) +
              .0722 * data.getUint8(i + 2);
        }
        return (sum * 100 / (image.width * image.height * 255)).round();
      } finally {
        image.dispose();
      }
    } finally {
      codec.dispose();
    }
  }

  Future<void> _pick(ImageSource source) async {
    if (picking || photos.length >= 2) return;
    setState(() => picking = true);
    try {
      final file = await (widget.picker ?? ImagePicker()).pickImage(
        source: source,
        maxWidth: 1800,
        maxHeight: 1800,
        imageQuality: 92,
        requestFullMetadata: false,
      );
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      final brightness = await _brightness(bytes);
      if (mounted) {
        setState(() => photos.add((bytes: bytes, brightness: brightness)));
      }
    } catch (_) {
      if (mounted) message(context, 'photo_failed');
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  @override
  Widget build(BuildContext context) => HealthPage(
    title: 'ai_teeth_scanner',
    content:
        (context) => [
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.tr(
                    photos.isEmpty
                        ? 'take_photo'
                        : photos.length == 1
                        ? 'add_comparison'
                        : 'compare_photos',
                  ),
                  style: heading,
                ),
                const SizedBox(height: 8),
                Text(
                  context.tr(photos.isEmpty ? 'good_lighting' : 'photo_zoom'),
                  style: detail,
                ),
                const SizedBox(height: 14),
                if (photos.isEmpty)
                  Container(
                    height: 190,
                    decoration: BoxDecoration(
                      color: const Color(0xFFECF5FF),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        const Icon(
                          Icons.center_focus_strong_rounded,
                          size: 170,
                          color: Color(0xFFB9D8FF),
                        ),
                        Image.asset(
                          'assets/image/happy.png',
                          width: 112,
                          excludeFromSemantics: true,
                        ),
                      ],
                    ),
                  ),
                for (final (i, photo) in photos.indexed)
                  Column(
                    key: ObjectKey(photo.bytes),
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: ColoredBox(
                          color: const Color(0xFF102344),
                          child: SizedBox(
                            height: photos.length == 1 ? 260 : 180,
                            width: double.infinity,
                            child: InteractiveViewer(
                              maxScale: 6,
                              child: Image.memory(
                                photo.bytes,
                                fit: BoxFit.contain,
                                gaplessPlayback: true,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          const Icon(
                            Icons.brightness_6_outlined,
                            color: blue,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              "${context.tr('brightness')}  ${photo.brightness}%",
                              style: detail,
                            ),
                          ),
                          IconButton(
                            tooltip: context.tr('remove_photo'),
                            onPressed:
                                picking
                                    ? null
                                    : () => setState(() => photos.removeAt(i)),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                    ],
                  ),
                if (picking) const LinearProgressIndicator(),
                if (photos.length < 2) ...[
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: blue,
                      minimumSize: const Size(0, 48),
                    ),
                    onPressed: picking ? null : () => _pick(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: Text(context.tr('camera')),
                  ),
                  OutlinedButton.icon(
                    onPressed:
                        picking ? null : () => _pick(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: Text(context.tr('gallery')),
                  ),
                ],
              ],
            ),
          ),
          Panel(
            inset: 0,
            child: HealthRow(
              Icons.privacy_tip_outlined,
              mint,
              context.tr('photo_private'),
              subtitle: context.tr('photo_note'),
            ),
          ),
        ],
  );
}
