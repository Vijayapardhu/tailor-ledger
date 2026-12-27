import 'package:flutter/material.dart';
import '../../l10n/messages.dart';
import '../../widgets/lesson_art.dart';
import '../../widgets/theme.dart';

/// All four lessons share the same anchors. Only the middle scrolls unless
/// the keyboard or landscape leaves too little room for the fixed controls.
class LessonPage extends StatelessWidget {
  final Lesson lesson;
  final String title;
  final Widget body, action;
  final VoidCallback? back;
  final bool practiceOnly;
  const LessonPage({
    super.key,
    required this.lesson,
    required this.title,
    required this.body,
    required this.action,
    this.back,
    this.practiceOnly = false,
  });
  @override
  Widget build(BuildContext context) {
    final total = practiceOnly ? 2 : 4;
    final step = lesson.index + 1 - (practiceOnly ? 2 : 0);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 490),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: LayoutBuilder(
                builder: (context, box) {
                  final compact = box.maxHeight < 650;
                  final header = Column(
                    children: [
                      Row(
                        children: [
                          SizedBox(
                            width: 48,
                            height: 56,
                            child: back == null
                                ? null
                                : BackButton(onPressed: back),
                          ),
                          Expanded(
                            child: Text(
                              Msg.app,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                                color: ink,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 48,
                            child: Text(
                              '$step / $total',
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                color: pine,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Semantics(
                        value: '$step / $total',
                        child: Row(
                          children: [
                            for (int i = 0; i < total; i++)
                              Expanded(
                                child: Container(
                                  height: 5,
                                  margin: EdgeInsets.only(left: i == 0 ? 0 : 6),
                                  decoration: BoxDecoration(
                                    color: i < step ? pine : line,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  );
                  final content = Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!keyboard) ...[
                        SizedBox(height: compact ? 12 : 22),
                        SizedBox(
                          height: compact ? 122 : 186,
                          child: LessonArt(lesson),
                        ),
                      ],
                      SizedBox(height: compact ? 14 : 24),
                      Semantics(
                        header: true,
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: ink,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      body,
                      const SizedBox(height: 12),
                    ],
                  );
                  final footer = Padding(
                    padding: EdgeInsets.only(top: 6, bottom: compact ? 10 : 22),
                    child: action,
                  );
                  if (box.maxHeight < 340) {
                    return SingleChildScrollView(
                      key: ValueKey(lesson),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [header, content, footer],
                      ),
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      header,
                      Expanded(
                        child: SingleChildScrollView(
                          key: ValueKey(lesson),
                          child: content,
                        ),
                      ),
                      footer,
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
