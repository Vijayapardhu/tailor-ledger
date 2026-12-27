import 'package:flutter/material.dart';
import '../../l10n/messages.dart';
import '../../storage/book.dart';
import '../../storage/profile.dart';
import '../../widgets/theme.dart';
import '../../widgets/app_zoom.dart';
import 'backup.dart';
import 'mic_practice.dart';

class SettingsPage extends StatefulWidget {
  final Book book;
  final VoidCallback reload;
  final Profile current;
  final ValueChanged<Profile> onProfile;
  const SettingsPage(
    this.book,
    this.reload, {
    required this.current,
    required this.onProfile,
    super.key,
  });
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late Profile profile = widget.current;
  bool busy = false;
  Future<void> update({
    String? name,
    Language? locale,
    TeluguFont? font,
    int? zoom,
  }) async {
    if (busy) return;
    final next = Profile(
      name ?? profile.name,
      locale ?? profile.locale,
      font: font ?? profile.font,
      zoom: zoom ?? profile.zoom,
      practiced: profile.practiced,
    );
    setState(() => busy = true);
    try {
      await next.save(widget.book.dir);
      if (!mounted) return;
      profile = next;
      language = next.locale;
      widget.onProfile(next);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(Msg.retry)));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String get nameLabel => tr('మీ పేరు', 'Your name', 'आपका नाम');
  Future<void> rename() async {
    final key = GlobalKey<FormState>();
    String name = profile.name;
    final result = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        scrollable: true,
        title: Text(nameLabel),
        content: Form(
          key: key,
          child: TextFormField(
            initialValue: name,
            autofocus: true,
            maxLength: 60,
            onChanged: (v) => name = v.trim(),
            validator: (_) => name.isEmpty ? Msg.nameError : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(MaterialLocalizations.of(c).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () {
              if (key.currentState!.validate()) Navigator.pop(c, name);
            },
            child: Text(Msg.save),
          ),
        ],
      ),
    );
    if (mounted && result != null) await update(name: result);
  }

  Future<void> choose<T>(
    String title,
    List<T> choices,
    T selected,
    Widget Function(T) label,
    void Function(T) save,
  ) async {
    final picked = await showModalBottomSheet<T>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            for (final v in choices)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Material(
                  color: selected == v ? mint : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  child: ListTile(
                    selected: selected == v,
                    title: label(v),
                    trailing: Icon(
                      selected == v
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                    ),
                    onTap: () => Navigator.pop(c, v),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    if (mounted && picked != null && picked != selected) save(picked);
  }

  Widget group(String heading, List<Widget> items) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(6, 22, 0, 9),
        child: Text(
          heading,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: muted,
            fontSize: 16,
          ),
        ),
      ),
      Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: ListTile.divideTiles(
            context: context,
            tiles: items,
          ).toList(),
        ),
      ),
    ],
  );
  Widget tile(IconData icon, String title, String? value, VoidCallback tap) =>
      ListTile(
        leading: Icon(icon, color: pine),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 17),
        ),
        subtitle: value == null ? null : Text(value),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: tap,
      );
  @override
  Widget build(BuildContext context) {
    final lang = tr('భాష', 'Language', 'भाषा');
    final zoom = tr('యాప్ పరిమాణం', 'App size', 'ऐप का आकार');
    final view = View.of(context);
    final width = view.physicalSize.width / view.devicePixelRatio;
    final max = (AppZoom.scale(width, 120) * 100).floor();
    final actual = profile.zoom.clamp(90, max);
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(title: Text(tr('సెట్టింగులు', 'Settings', 'सेटिंग्स'))),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: AbsorbPointer(
                absorbing: busy,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
                  children: [
                    Material(
                      color: ink,
                      borderRadius: BorderRadius.circular(22),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                        leading: const CircleAvatar(
                          backgroundColor: apricot,
                          child: Icon(Icons.person_outline_rounded, color: ink),
                        ),
                        title: Text(
                          profile.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 22,
                          ),
                        ),
                        subtitle: Text(
                          nameLabel,
                          style: const TextStyle(color: mint),
                        ),
                        trailing: const Icon(
                          Icons.edit_outlined,
                          color: apricot,
                        ),
                        onTap: rename,
                      ),
                    ),
                    group(
                      tr('భాష, రూపం', 'Language & display', 'भाषा और स्क्रीन'),
                      [
                        tile(
                          Icons.translate_rounded,
                          lang,
                          profile.locale.label,
                          () => choose(
                            lang,
                            Language.values,
                            profile.locale,
                            (v) => Text(v.label),
                            (v) => update(locale: v),
                          ),
                        ),
                        if (profile.locale == Language.telugu)
                          tile(
                            Icons.text_fields_rounded,
                            'తెలుగు అక్షరాలు',
                            profile.font.label,
                            () => choose(
                              'తెలుగు అక్షరాలు',
                              TeluguFont.values,
                              profile.font,
                              (v) => Text(
                                '${v.label}\nకొలతలు · కవర్ ఎక్కడ?',
                                style: TextStyle(
                                  fontFamily: v.family,
                                  fontSize: 19,
                                  letterSpacing: 0,
                                ),
                              ),
                              (v) => update(font: v),
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.zoom_in_rounded,
                                    color: pine,
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Text(
                                      zoom,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '$actual%',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: pine,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  IconButton.filledTonal(
                                    tooltip: tr(
                                      'తగ్గించండి',
                                      'Smaller',
                                      'छोटा करें',
                                    ),
                                    onPressed: actual <= 90
                                        ? null
                                        : () => update(
                                            zoom: ((actual - 1) ~/ 10) * 10,
                                          ),
                                    icon: const Icon(Icons.remove),
                                  ),
                                  Expanded(
                                    child: TextButton(
                                      onPressed: profile.zoom == 100
                                          ? null
                                          : () => update(zoom: 100),
                                      child: Text(
                                        tr('సాధారణం', 'Reset', 'सामान्य'),
                                      ),
                                    ),
                                  ),
                                  IconButton.filledTonal(
                                    tooltip: tr(
                                      'పెంచండి',
                                      'Larger',
                                      'बड़ा करें',
                                    ),
                                    onPressed: actual >= max
                                        ? null
                                        : () => update(
                                            zoom: (actual + 10).clamp(90, max),
                                          ),
                                    icon: const Icon(Icons.add),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    group(tr('సహాయం', 'Help', 'सहायता'), [
                      tile(
                        Icons.mic_none_rounded,
                        practiceTitle,
                        null,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (c) => MicPractice(() async {
                              Navigator.pop(c);
                            }),
                          ),
                        ),
                      ),
                    ]),
                    group(tr('బ్యాకప్', 'Backups', 'बैकअप'), [
                      BackupPanel(widget.book, widget.reload),
                    ]),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
