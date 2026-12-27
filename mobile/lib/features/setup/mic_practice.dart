import 'lesson_page.dart';
import '../../widgets/lesson_art.dart';
import 'package:flutter/material.dart';
import '../../l10n/messages.dart';
import '../../services/assistant.dart';
import '../../widgets/theme.dart';
import '../orders/measurement_mic.dart';

String get practiceTitle =>
    tr('మైక్ వాడి చూద్దాం', 'Try the microphone', 'माइक आज़माएँ');

/// Uses the phone recognizer only. No order, history or audio is saved.
class MicPractice extends StatefulWidget {
  final Future<void> Function() finish;
  final bool onboarding;
  final VoidCallback? onBack;
  const MicPractice(
    this.finish, {
    this.onboarding = false,
    this.onBack,
    super.key,
  });
  @override
  State<MicPractice> createState() => _MicPracticeState();
}

class _MicPracticeState extends State<MicPractice> {
  final ai = Assistant();
  bool hold = false, busy = false, gestureHeld = false;
  String heard = '', error = '';
  bool get matched => heard.isNotEmpty && gestureHeld == hold;
  String get example => hold
      ? tr('షోల్డర్ 33', 'Shoulder 33', 'कंधा 33')
      : tr('కొత్త ఆర్డర్', 'New order', 'नया ऑर्डर');
  String get title => hold
      ? tr('నొక్కి పట్టుకోండి', 'Hold while speaking', 'दबाकर बोलें')
      : tr('ఒక్కసారి నొక్కండి', 'Tap once', 'एक बार दबाएँ');
  String get instruction => hold
      ? tr(
          'మైక్ నొక్కి పట్టుకుని, రంగు మారాక కొలత చెప్పి వదలండి.',
          'Hold the mic until it changes colour. Say the measurement, then release.',
          'माइक दबाकर रखें। रंग बदलने पर नाप बोलें और छोड़ें।',
        )
      : tr(
          'మైక్ నొక్కి, మాట్లాడండి. మీరు ఆగితే మైక్ ఆగుతుంది.',
          'Tap the mic, speak, then pause. It stops on its own.',
          'माइक दबाएँ, बोलें और रुकें। माइक अपने आप बंद होगा।',
        );
  void play() => readOut(context, ai, '$instruction $example');
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) play();
    });
  }

  @override
  void dispose() {
    ai.stop();
    super.dispose();
  }

  Future<void> run(Future<void> Function() fn) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = '';
    });
    try {
      await fn();
    } catch (e) {
      if (mounted) {
        setState(() => error = e is BridgeError ? e.message : Msg.micFailed);
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> finish() => run(() async {
    try {
      await widget.finish();
    } catch (_) {
      if (mounted) setState(() => error = Msg.retry);
    }
  });
  void next() {
    if (hold) {
      finish();
      return;
    }
    setState(() {
      hold = true;
      heard = '';
      error = '';
    });
    play();
  }

  void back() {
    if (busy) return;
    if (hold) {
      setState(() {
        hold = false;
        heard = '';
        error = '';
      });
      play();
    } else if (widget.onBack != null) {
      widget.onBack!();
    } else {
      Navigator.maybePop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canPop = !hold && widget.onBack == null && !busy;
    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (ok, _) {
        if (!ok && !canPop && !busy) back();
      },
      child: LessonPage(
        lesson: hold ? Lesson.hold : Lesson.tap,
        practiceOnly: !widget.onboarding,
        back: busy ? null : back,
        title: title,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    instruction,
                    style: const TextStyle(fontSize: 17, color: ink),
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: Msg.listen,
                  onPressed: busy ? null : play,
                  icon: const Icon(Icons.volume_up_outlined),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Semantics(
              liveRegion: true,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: matched ? mint : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    Text(
                      heard.isEmpty
                          ? tr('ఇలా చెప్పండి', 'Try saying', 'ऐसे बोलें')
                          : matched
                          ? tr(
                              'మీరు చెప్పింది ఇదేనా?',
                              'Is this what you said?',
                              'क्या आपने यही कहा था?',
                            )
                          : title,
                      style: const TextStyle(
                        color: pine,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      heard.isEmpty ? '“$example”' : heard,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 23,
                        color: ink,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (error.isNotEmpty)
              Semantics(
                liveRegion: true,
                child: Text(error, style: const TextStyle(color: Colors.red)),
              ),
            const SizedBox(height: 12),
            Text(
              tr(
                'ఇది సాధన మాత్రమే. ఆర్డర్ సేవ్ కాదు.',
                'Practice only. No order will be saved.',
                'यह अभ्यास है। ऑर्डर सेव नहीं होगा।',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(color: muted),
            ),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                if (matched)
                  TextButton.icon(
                    onPressed: busy
                        ? null
                        : () => setState(() {
                            heard = '';
                            error = '';
                          }),
                    icon: const Icon(Icons.replay),
                    label: Text(tr('మళ్లీ చెప్పండి', 'Try again', 'फिर बोलें')),
                  ),
                TextButton(
                  onPressed: busy ? null : finish,
                  child: Text(
                    tr('ఇప్పటికి దాటవేయండి', 'Skip practice', 'अभी छोड़ें'),
                  ),
                ),
              ],
            ),
          ],
        ),
        action: matched
            ? FilledButton.icon(
                onPressed: busy ? null : next,
                iconAlignment: IconAlignment.end,
                icon: Icon(
                  hold ? Icons.check_rounded : Icons.arrow_forward_rounded,
                ),
                label: Text(hold ? Msg.done : tr('తర్వాత', 'Next', 'आगे')),
              )
            : MeasurementMic(
                ai: ai,
                prompt: title,
                run: run,
                gesture: (v) => gestureHeld = v,
                append: (result) => setState(() => heard = result.transcript),
                inLesson: true,
              ),
      ),
    );
  }
}
