import 'dart:async';
import 'package:flutter/material.dart';
import '../l10n/messages.dart';
import '../services/speech_pause.dart';

class Listening extends StatefulWidget {
  final Future<int> Function() peak;
  final int Function()? elapsedMs;
  const Listening(this.peak, {this.elapsedMs, super.key});
  @override
  State<Listening> createState() => _ListeningState();
}

class _ListeningState extends State<Listening> with WidgetsBindingObserver {
  final detector = SpeechPause();
  bool closed = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    monitor();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) close(false);
  }

  void close(bool? result) {
    if (!closed && mounted && ModalRoute.of(context)?.isCurrent == true) {
      closed = true;
      Navigator.pop(context, result);
    }
  }

  Future<void> monitor() async {
    final watch = Stopwatch()..start();
    while (mounted && !closed) {
      await Future<void>.delayed(const Duration(milliseconds: 120));
      if (!mounted || closed) return;
      try {
        final level = await widget.peak().timeout(const Duration(seconds: 1));
        if (!mounted || closed) return;
        final end = detector.sample(
          widget.elapsedMs?.call() ?? watch.elapsedMilliseconds,
          level,
        );
        if (end != null) {
          close(end == SpeechEnd.quiet ? null : true);
          return;
        }
        if (detector.voiced == 2) setState(() {});
      } catch (_) {
        close(null);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(Msg.speakNow, textAlign: TextAlign.center),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          detector.voiced > 1 ? Icons.graphic_eq : Icons.mic,
          size: 52,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 12),
        Text(
          tr(
            'మాట్లాడటం ఆపితే మైక్ ఆగుతుంది',
            'Pause when finished. The mic stops automatically.',
            'बोलना बंद करते ही माइक रुक जाएगा।',
          ),
          textAlign: TextAlign.center,
        ),
      ],
    ),
    actions: [
      TextButton(onPressed: () => close(false), child: Text(Msg.cancel)),
      if (detector.voiced > 1)
        IconButton(
          tooltip: Msg.done,
          onPressed: () => close(true),
          icon: const Icon(Icons.stop_circle_outlined),
        ),
    ],
  );
}
