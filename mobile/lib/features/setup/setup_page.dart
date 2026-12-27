import 'lesson_page.dart';
import 'package:flutter/material.dart';
import '../../l10n/messages.dart';
import '../../storage/profile.dart';
import '../../storage/book.dart';
import '../../widgets/theme.dart';
import '../../widgets/lesson_art.dart';

class SetupPage extends StatefulWidget {
  final Book book;
  final VoidCallback reload;
  final Profile? previous;
  const SetupPage(this.book, this.reload, {this.previous, super.key});
  @override
  State<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends State<SetupPage> {
  late final name = TextEditingController(text: widget.previous?.name);
  late bool naming = widget.previous != null;
  bool saving = false;
  String? error;
  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> advance() async {
    if (saving) return;
    if (!naming) {
      setState(() => naming = true);
      return;
    }
    if (name.text.trim().isEmpty) {
      setState(() => error = Msg.nameError);
      return;
    }
    setState(() => saving = true);
    try {
      await Profile(
        name.text.trim(),
        language,
        font: widget.previous?.font ?? TeluguFont.hind,
        zoom: widget.previous?.zoom ?? 100,
      ).save(widget.book.dir);
      if (mounted) widget.reload();
    } catch (_) {
      if (mounted) {
        setState(() {
          saving = false;
          error = Msg.retry;
        });
      }
    }
  }

  void back() => setState(() {
    naming = false;
    error = null;
  });
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !naming,
    onPopInvokedWithResult: (ok, _) {
      if (!ok && !saving) back();
    },
    child: LessonPage(
      lesson: naming ? Lesson.name : Lesson.language,
      back: naming && !saving ? back : null,
      title: naming
          ? tr('మీ పేరు ఏమిటి?', 'What’s your name?', 'आपका नाम क्या है?')
          : tr('మీ భాష ఎంచుకోండి', 'Choose a language', 'भाषा चुनें'),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!naming)
            for (final l in Language.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Material(
                  color: l == language ? mint : Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(17),
                    side: BorderSide(color: l == language ? pine : line),
                  ),
                  child: ListTile(
                    selected: l == language,
                    title: Text(
                      l.label,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    trailing: Icon(
                      l == language
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked,
                      color: l == language ? pine : muted,
                    ),
                    onTap: () => setState(() => language = l),
                  ),
                ),
              )
          else ...[
            TextField(
              controller: name,
              maxLength: 60,
              enabled: !saving,
              onSubmitted: (_) => advance(),
              decoration: InputDecoration(
                labelText: tr('మీ పేరు', 'Your name', 'आपका नाम'),
                errorText: error,
              ),
            ),
            Text(
              tr(
                'ఆర్డర్లు ఈ ఫోన్‌లోనే ఉంటాయి. మీ అనుమతితోనే Sarvam వాడతాం.',
                'Orders stay on this phone. Sarvam processing is optional.',
                'ऑर्डर इसी फ़ोन में रहते हैं। Sarvam वैकल्पिक है।',
              ),
              style: const TextStyle(color: muted, fontSize: 16),
            ),
          ],
        ],
      ),
      action: FilledButton.icon(
        onPressed: saving ? null : advance,
        iconAlignment: IconAlignment.end,
        icon: const Icon(Icons.arrow_forward_rounded),
        label: Text(tr('తర్వాత', 'Next', 'आगे')),
      ),
    ),
  );
}
