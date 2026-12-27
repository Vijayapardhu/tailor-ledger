import 'package:flutter/material.dart';
import '../../l10n/messages.dart';
import '../../widgets/theme.dart';
import '../../widgets/studio_art.dart';

/// Preserve every original line and unit, including handwritten fractions.
class MeasurementSheet extends StatelessWidget {
  final String name, garment, notes;
  final VoidCallback edit;
  const MeasurementSheet({
    super.key,
    required this.name,
    required this.garment,
    required this.notes,
    required this.edit,
  });
  @override
  Widget build(BuildContext context) {
    final who = [name, garment].where((s) => s.isNotEmpty).join('  ·  ');
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: line),
        borderRadius: BorderRadius.circular(19),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(
            color: mint,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 7, 6, 7),
              child: Row(
                children: [
                  const Icon(Icons.straighten_rounded, color: pine),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      who.isEmpty ? Msg.sizes.split(' · ').first : who,
                      style: const TextStyle(
                        color: ink,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: edit,
                    tooltip: Msg.edit,
                    icon: const Icon(Icons.edit_outlined, color: pine),
                  ),
                ],
              ),
            ),
          ),
          InkWell(
            onTap: edit,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(11, 18, 11, 18),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(
                        4,
                        (_) => const CircleAvatar(
                          radius: 4,
                          backgroundColor: line,
                        ),
                      ),
                    ),
                  ),
                  const VerticalDivider(color: Color(0xffefb9aa), width: 1),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(17, 14, 14, 26),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 134),
                        child: Text(
                          notes.isEmpty
                              ? tr(
                                  'ఇక్కడ కొలతలు రాయండి',
                                  'Write measurements here',
                                  'यहाँ नाप लिखें',
                                )
                              : notes,
                          style: TextStyle(
                            fontSize: 21,
                            height: 1.95,
                            color: notes.isEmpty ? muted : ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Stitch(),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
            child: Text(
              tr(
                'ఒక్కో కొలత చెప్పి ఆగండి.',
                'Say one measurement, then pause.',
                'एक नाप बोलें, फिर रुकें।',
              ),
              style: const TextStyle(color: muted, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}
