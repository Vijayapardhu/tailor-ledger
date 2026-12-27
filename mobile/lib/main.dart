import 'widgets/app_zoom.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'l10n/messages.dart';
import 'models/order.dart';
import 'features/home/home_page.dart';
import 'storage/book.dart';
import 'services/assistant.dart';
import 'widgets/theme.dart';
import 'storage/profile.dart';
import 'features/setup/setup_page.dart';
import 'features/setup/backup.dart';
import 'features/setup/mic_practice.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    for (final font in TeluguFont.values) {
      yield LicenseEntryWithLineBreaks([
        font.displayName,
      ], await rootBundle.loadString('assets/fonts/${font.license}'));
    }
  });
  runApp(const Bootstrap());
}

class Bootstrap extends StatefulWidget {
  const Bootstrap({super.key});
  @override
  State<Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<Bootstrap> {
  Book? book;
  Profile? profile;
  List<Order>? orders;
  bool failed = false, editingSetup = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      failed = false;
      orders = null;
    });
    try {
      final b = Book(Directory(await device.invokeMethod('dir')));
      book = b;
      profile = await Profile.read(b.dir);
      language = profile?.locale ?? Language.telugu;
      orders = await b.read();
    } catch (_) {
      failed = true;
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: Msg.app,
    builder: (context, child) => AppZoom(profile?.zoom ?? 100, child!),
    theme: bookTheme(profile?.font ?? TeluguFont.hind),
    home: failed
        ? Scaffold(
            body: SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Text(
                    tr(
                      'పుస్తకం తెరవలేదు. పాత వివరాలు మార్చలేదు.',
                      'Could not open the book. Existing files are unchanged.',
                      'बही नहीं खुली। पिछली फ़ाइलें नहीं बदलीं।',
                    ),
                  ),
                  FilledButton(
                    onPressed: load,
                    child: Text(
                      tr('మళ్ళీ ప్రయత్నించండి', 'Retry', 'फिर प्रयास करें'),
                    ),
                  ),
                  if (book != null) BackupPanel(book!, load, damaged: true),
                ],
              ),
            ),
          )
        : orders == null
        ? const Scaffold(body: Center(child: CircularProgressIndicator()))
        : profile == null || editingSetup
        ? SetupPage(book!, () {
            editingSetup = false;
            load();
          }, previous: profile)
        : !profile!.practiced
        ? MicPractice(
            () async {
              final updated = Profile(
                profile!.name,
                profile!.locale,
                practiced: true,
                font: profile!.font,
                zoom: profile!.zoom,
              );
              await updated.save(book!.dir);
              if (mounted) setState(() => profile = updated);
            },
            onboarding: true,
            onBack: () => setState(() => editingSetup = true),
          )
        : Home(
            book!,
            orders!,
            profile: profile,
            onProfile: (p) => setState(() => profile = p),
            reload: load,
          ),
  );
}

class TailorApp extends StatelessWidget {
  final Book book;
  final List<Order> initial;
  const TailorApp(this.book, this.initial, {super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: Msg.app,
    theme: bookTheme(),
    home: Home(book, initial),
  );
}
