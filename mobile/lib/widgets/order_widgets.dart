import 'dart:io';
import 'package:flutter/material.dart';
import '../models/order.dart';
import '../l10n/messages.dart';

Widget picture(BuildContext context, Order o, String key) => Semantics(
  label: key == 'bagPhoto' ? Msg.bagPhoto : Msg.notePhoto,
  button: true,
  child: InkWell(
    onTap: () => showDialog(
      context: context,
      builder: (ctx) => Dialog.fullscreen(
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                maxScale: 6,
                child: Image.file(
                  File(o[key]),
                  errorBuilder: (_, e, s) => const Icon(Icons.broken_image),
                ),
              ),
            ),
            const SafeArea(child: CloseButton()),
          ],
        ),
      ),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Image.file(
        File(o[key]),
        height: 190,
        cacheWidth: 680,
        fit: BoxFit.contain,
        errorBuilder: (_, e, s) => const Icon(Icons.broken_image),
      ),
    ),
  ),
);
Widget pair(Widget a, Widget b) => LayoutBuilder(
  builder: (c, size) {
    if (size.maxWidth < 290 || MediaQuery.textScalerOf(c).scale(16) > 21) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [a, const SizedBox(height: 8), b],
      );
    }
    return Row(
      children: [
        Expanded(child: a),
        const SizedBox(width: 8),
        Expanded(child: b),
      ],
    );
  },
);
