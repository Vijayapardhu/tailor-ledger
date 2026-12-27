import 'package:flutter/material.dart';
import '../../l10n/messages.dart';

import '../../widgets/studio_art.dart';
import '../../widgets/theme.dart';

class LedgerHeader extends StatelessWidget {
  final String name;

  final VoidCallback listen;
  final Widget metrics;
  const LedgerHeader({
    required this.name,
    required this.listen,
    required this.metrics,
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    final greeting = name.isEmpty
        ? Msg.app
        : tr('నమస్తే, $name', 'Hello, $name', 'नमस्ते, $name');
    final prompt = tr('లెక్క వినండి', 'Hear totals', 'हिसाब सुनें');
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: ink,
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 9, 8, 5),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        greeting,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: paper,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: listen,
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.standard,
                          foregroundColor: apricot,
                          side: const BorderSide(color: Color(0xff67847b)),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          minimumSize: const Size(48, 48),
                        ),
                        label: Text(
                          prompt,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        icon: const Icon(Icons.volume_up_outlined, size: 20),
                      ),
                    ],
                  ),
                ),
                MachineArt(
                  width:
                      MediaQuery.sizeOf(context).width < 350 ||
                          MediaQuery.textScalerOf(context).scale(16) > 21
                      ? 99
                      : 150,
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Stitch(color: Color(0xff719087)),
          ),
          metrics,
        ],
      ),
    );
  }
}

class ActionDock extends StatelessWidget {
  final VoidCallback? speak, create;
  final bool busy;
  const ActionDock({
    required this.speak,
    required this.create,
    required this.busy,
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    final mic = FilledButton.icon(
      onPressed: speak,
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
        minimumSize: const Size(48, 62),
      ),
      icon: const Icon(Icons.mic_rounded, size: 27),
      label: Text(busy ? Msg.wait : Msg.tapSpeak, textAlign: TextAlign.center),
    );
    final add = FilledButton.icon(
      onPressed: create,
      style: FilledButton.styleFrom(
        backgroundColor: apricot,
        foregroundColor: ink,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
        minimumSize: const Size(48, 62),
      ),
      icon: const Icon(Icons.add_rounded),
      label: Text(Msg.newOrder, textAlign: TextAlign.center),
    );
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: LayoutBuilder(
            builder: (_, b) =>
                MediaQuery.textScalerOf(context).scale(16) > 22 ||
                    b.maxWidth < 282
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [mic, const SizedBox(height: 6), add],
                  )
                : Row(
                    children: [
                      Expanded(flex: 6, child: mic),
                      const SizedBox(width: 10),
                      Expanded(flex: 5, child: add),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
