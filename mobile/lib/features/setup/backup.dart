import 'package:flutter/material.dart';
import '../../l10n/messages.dart';
import '../../services/assistant.dart';
import '../../storage/book.dart';

class BackupPanel extends StatefulWidget {
  final Book book;
  final VoidCallback reload;
  final bool damaged;
  const BackupPanel(this.book, this.reload, {this.damaged = false, super.key});
  @override
  State<BackupPanel> createState() => _BackupPanelState();
}

class _BackupPanelState extends State<BackupPanel> {
  bool busy = false;
  String status = '';
  Future<void> transfer(String action) async {
    if (busy) return;
    final b = widget.book;
    setState(() {
      busy = true;
      status = '';
    });
    try {
      if (action == 'export') {
        if (!await confirm(
          context,
          tr('బ్యాకప్', 'Export backup', 'बैकअप'),
          tr(
            'ఫోటోలు, ఫోన్ నంబర్లు ఉంటాయి. ఈ ఫైల్‌కు పాస్‌వర్డ్ లేదు. సురక్షితమైన చోట దాచండి.',
            'The unencrypted file contains photos, numbers and notes. Save only to a protected local folder.',
            'फोटो और नंबर वाली फ़ाइल एन्क्रिप्टेड नहीं है। सुरक्षित जगह चुनें।',
          ),
        )) {
          return;
        }
        await b.exportBackup();
        if (await device.invokeMethod('export') == true) {
          status = tr('బ్యాకప్ పూర్తయింది', 'Backup exported', 'बैकअप सहेजा');
        }
        return;
      }
      if (action == 'previous') {
        if (!await confirm(
          context,
          tr('మునుపటి కాపీ', 'Previous snapshot', 'पिछली प्रति'),
          tr(
            'చివరి మార్పు పోవచ్చు. కొనసాగించాలా?',
            'Restore the previous snapshot? The latest change may be lost.',
            'पिछली प्रति वापस लाएँ? अंतिम बदलाव खो सकता है।',
          ),
        )) {
          return;
        }
        await b.recoverPrevious();
      } else {
        if (await device.invokeMethod('import') != true) return;
        final count = await b.importBackup();
        if (!mounted ||
            !await confirm(
              context,
              tr('పునరుద్ధరణ', 'Restore backup', 'बहाल करें'),
              tr(
                '$count ఆర్డర్లతో ఈ పుస్తకం మార్చాలా?',
                'Replace the whole book with $count orders? This does not merge orders.',
                'पूरी बही को $count ऑर्डरों से बदलें?',
              ),
            )) {
          return;
        }
        await b.importBackup(apply: true, damaged: widget.damaged);
      }
      if (mounted) widget.reload();
    } catch (_) {
      status = tr(
        'పూర్తి కాలేదు. ఫైల్, ఖాళీ స్థలం, ఫోటోలు తనిఖీ చేయండి.',
        'Could not finish. Check file format, available space and missing photos.',
        'पूरा नहीं हुआ। फ़ाइल, खाली जगह और फोटो जाँचें।',
      );
    } finally {
      try {
        if (await b.transfer.exists()) await b.transfer.delete();
      } catch (_) {}
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (busy) const LinearProgressIndicator(),
      if (!widget.damaged)
        ListTile(
          enabled: !busy,
          leading: const Icon(Icons.file_upload_outlined),
          title: Text(tr('బ్యాకప్ తీసుకోండి', 'Export backup', 'बैकअप सहेजें')),
          onTap: () => transfer('export'),
        ),
      ListTile(
        enabled: !busy,
        leading: const Icon(Icons.file_download_outlined),
        title: Text(tr('బ్యాకప్ తెరవండి', 'Restore backup', 'बैकअप बहाल करें')),
        subtitle: const Text('JSON · 48 MiB'),
        onTap: () => transfer('import'),
      ),
      if (widget.damaged)
        ListTile(
          enabled: !busy,
          leading: const Icon(Icons.restore),
          title: Text(
            tr(
              'మునుపటి కాపీ',
              'Recover previous snapshot',
              'पिछली प्रति वापस लाएँ',
            ),
          ),
          onTap: () => transfer('previous'),
        ),
      if (status.isNotEmpty) Semantics(liveRegion: true, child: Text(status)),
    ],
  );
}
