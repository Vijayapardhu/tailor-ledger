import 'dart:async';
import 'package:flutter/material.dart';
import '../../l10n/messages.dart';
import '../../services/assistant.dart';

class MeasurementMic extends StatefulWidget {
  final Assistant ai;
  final bool inLesson;
  final ValueChanged<bool>? gesture;
  final String? prompt;
  final Future<void> Function(Future<void> Function()) run;
  final ValueChanged<Dictation> append;

  const MeasurementMic({
    super.key,
    this.inLesson = false,
    this.gesture,
    this.prompt,
    required this.ai,
    required this.run,
    required this.append,
  });
  @override
  State<MeasurementMic> createState() => _MeasurementMicState();
}

class _MeasurementMicState extends State<MeasurementMic>
    with WidgetsBindingObserver {
  Completer<bool>? release;
  bool listening = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      finish(false);
    }
  }

  void finish(bool use) {
    final current = release;
    if (current != null && !current.isCompleted) current.complete(use);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    finish(false);
    super.dispose();
  }

  Future<void> tap() async {
    if (release != null) return;
    await widget.run(() async {
      widget.gesture?.call(false);
      if (!mounted) return;
      if (widget.ai.cloud) {
        final d = await widget.ai.dictate(context);
        if (mounted && d != null) widget.append(d);
      } else {
        final raw = await widget.ai.hear(context);
        if (mounted && raw != null && raw.trim().isNotEmpty) {
          widget.append(Dictation(raw, raw, false));
        }
      }
    });
  }

  Future<void> start() async {
    if (release != null) return;
    final end = release = Completer<bool>();
    try {
      await widget.run(() async {
        if (!mounted || end.isCompleted) return;
        widget.gesture?.call(true);
        final result = await widget.ai.heldMeasurement(context, end, () {
          if (mounted) setState(() => listening = true);
        });
        if (mounted && result != null) widget.append(result);
      });
    } finally {
      release = null;
      if (mounted) setState(() => listening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = listening
        ? tr(
            'మాట్లాడండి · వదిలితే ఆగుతుంది',
            'Speak · release to finish',
            'बोलें · छोड़ते ही रुकेगा',
          )
        : widget.prompt ??
              tr(
                'నొక్కి చెప్పండి లేదా నొక్కి పట్టుకోండి',
                'Tap or hold to speak',
                'बोलने के लिए दबाएँ या दबाकर रखें',
              );
    return Semantics(
      button: true,
      label: label,
      liveRegion: listening,
      onTap: tap,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onLongPressStart: (_) => start(),
          onLongPressEnd: (_) => finish(true),
          onLongPressCancel: () => finish(false),
          onTap: tap,
          child: AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 160),
            constraints: const BoxConstraints(minHeight: 56),
            padding: EdgeInsets.symmetric(
              vertical: widget.inLesson ? 12 : 17,
              horizontal: 12,
            ),
            margin: widget.inLesson
                ? EdgeInsets.zero
                : const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: listening
                  ? const Color(0xff992940)
                  : const Color(0xff075b50),
              borderRadius: BorderRadius.circular(17),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  listening ? Icons.graphic_eq : Icons.mic,
                  color: Colors.white,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
