import 'dart:io';
import 'package:flutter/material.dart';
import 'ledger.dart';
import 'assistant.dart';
import 'order_page.dart';
import 'questions.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final book = Book(Directory(await device.invokeMethod('dir')));
    runApp(TailorApp(book, book.load()));
  } catch (_) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(child: Text('పుస్తకం తెరవలేదు. పాత వివరాలు మార్చలేదు.')),
        ),
      ),
    );
  }
}

const ink = Color(0xff282344),
    purple = Color(0xff5d43bb),
    mist = Color(0xffebe6ff);

class TailorApp extends StatelessWidget {
  final Book book;
  final List<Order> initial;
  const TailorApp(this.book, this.initial, {super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'కుట్టు పుస్తకం',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: purple,
        primary: purple,
        surface: Colors.white,
      ),
      scaffoldBackgroundColor: const Color(0xfff8f7fc),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xfff8f7fc),
        foregroundColor: ink,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size(48, 52)),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
          borderSide: BorderSide.none,
        ),
      ),
    ),
    home: Home(book, initial),
  );
}

class Home extends StatefulWidget {
  final Book book;
  final List<Order> initial;
  const Home(this.book, this.initial, {super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  late List<Order> orders = widget.initial;
  final ai = Assistant();
  final search = TextEditingController();
  String filter = 'అన్నీ', heard = '';
  bool busy = false;
  Answer? answer;
  Summary get summary => Summary(orders);
  List<Order> get shown =>
      answer?.orders ??
      find(switch (filter) {
        'బాకీలు' => summary.unpaid,
        'పని మిగిలింది' => orders.where((o) => o.open).toList(),
        'ధర లేదు' => orders.where((o) => o.total == null).toList(),
        _ => orders,
      }, search.text);
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> open([Order? old, String note = '', String start = '']) async {
    await ai.stop();
    if (!mounted) return;
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => OrderPage(
          old: old,
          book: widget.book,
          orders: orders,
          ai: ai,
          initial: note,
          start: start,
        ),
      ),
    );
    if (result == true && mounted) {
      setState(() {
        orders = widget.book.load();
        answer = null;
        filter = 'అన్నీ';
        search.clear();
        heard = '';
      });
    }
  }

  Future<void> mode() async {
    if (ai.cloud) {
      await ai.stop();
      setState(() => ai.cloud = false);
      return;
    }
    if (!await confirm(
      context,
      'Sarvam · USB',
      'డెమో డేటా మాత్రమే. మైక్ రికార్డింగ్, కొలతల ఫోటో, నోట్స్, సవరణలు, చదివే ఆర్డర్ వివరాలు ల్యాప్‌టాప్ ద్వారా Sarvam కు వెళ్తాయి. కవర్ ఫోటో ఫోన్‌లోనే ఉంటుంది. ఈ సెషన్‌కు అనుమతించాలా?',
      action: 'అనుమతించు',
    )) {
      return;
    }
    try {
      if (await ai.api('enabled') != 'yes') throw Exception();
      if (mounted) setState(() => ai.cloud = true);
    } catch (_) {
      if (mounted) {
        message(context, 'Sarvam అందుబాటులో లేదు · Check USB and server key');
      }
    }
  }

  Future<void> balance(String words) async {
    var result = balanceAnswer(orders, words);
    if (result.choose) {
      readOut(context, ai, result.message);
      final options = result.orders;
      final selected = await showModalBottomSheet<String>(
        context: context,
        builder: (c) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(title: Text(result.message)),
              for (final id in options.map((o) => o.customer).toSet())
                Builder(
                  builder: (_) {
                    final o = options.firstWhere((v) => v.customer == id);
                    return ListTile(
                      title: Text(o.title),
                      subtitle: Text(
                        [
                          o['phone'],
                          o['tag'],
                          o['cover'],
                        ].where((v) => v.isNotEmpty).join(' · '),
                      ),
                      onTap: () => Navigator.pop(c, id),
                    );
                  },
                ),
            ],
          ),
        ),
      );
      if (!mounted || selected == null) return;
      result = accountAnswer(
        options.where((o) => o.customer == selected).toList(),
      );
    }
    setState(() {
      answer = result;
      filter = result.global ? 'బాకీలు' : 'ఖాతా';
    });
    await readOut(context, ai, result.message);
  }

  Future<void> command() async {
    setState(() => busy = true);
    try {
      final words = await ai.hear(context);
      if (!mounted || words == null || words.trim().isEmpty) return;
      setState(() {
        heard = '${ai.cloud ? 'Saaras' : 'ఫోన్'} · $words';
        answer = null;
        search.clear();
        filter = 'అన్నీ';
      });
      if (wantsNew(words)) {
        await open(null, words);
        return;
      }
      if (wantsDues(words)) {
        await balance(words);
        return;
      }
      setState(() => search.text = words);
      if (ai.cloud && RegExp('[ఀ-౿]').hasMatch(words)) {
        try {
          final translated = await ai.api('translate', {'note': words});
          if (mounted) {
            setState(() {
              heard += '\nMayura · $translated';
              search.text = '$words $translated';
            });
          }
        } catch (_) {
          if (mounted) {
            message(context, 'Mayura అందుబాటులో లేదు · అసలు మాటలతో వెతికాను');
          }
        }
      }
      if (!mounted) return;
      final found = coverMatches(orders, search.text);
      final reply = found.isEmpty
          ? 'దొరకలేదు. పేరు లేదా ట్యాగ్ చెప్పండి'
          : found.length == 1
          ? 'ఒక అవకాశం. ఫోటో చూసి సరిచూడండి. ${found.first.whereText}'
          : '${found.length} ఆర్డర్లు కనిపించాయి. ఫోటో చూసి ఎంచుకోండి.';
      setState(() => answer = Answer(reply, found));
      await readOut(context, ai, reply);
    } catch (e) {
      if (mounted) {
        message(
          context,
          'మైక్ పని చేయలేదు. టైప్ చేయండి లేదా Sarvam కనెక్ట్ చేయండి',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget metric(String key, String value) => Expanded(
    child: InkWell(
      onTap: () {
        setState(() {
          filter = key;
          answer = null;
          search.clear();
          heard = '';
        });
        if (key == 'బాకీలు') readOut(context, ai, summary.report);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          children: [
            FittedBox(
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                  color: ink,
                ),
              ),
            ),
            Text(
              key,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13),
            ),
          ],
        ),
      ),
    ),
  );
  Widget tile(Order o) {
    final tag = o['tag'];
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => open(o),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: o['bagPhoto'].isEmpty
                    ? const ColoredBox(
                        color: mist,
                        child: SizedBox(
                          width: 72,
                          height: 90,
                          child: Icon(
                            Icons.shopping_bag_outlined,
                            color: purple,
                            size: 32,
                          ),
                        ),
                      )
                    : Image.file(
                        File(o['bagPhoto']),
                        width: 72,
                        height: 90,
                        fit: BoxFit.cover,
                        cacheWidth: 250,
                        errorBuilder: (_, e, s) =>
                            const Icon(Icons.broken_image),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      o.title.isEmpty ? o['phone'] : o.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                        color: ink,
                      ),
                    ),
                    if (o['phone'].isNotEmpty) Text(o['phone']),
                    if (tag.isNotEmpty || o['cover'].isNotEmpty)
                      Text(
                        '$tag  ${o['cover']}'.trim(),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    Text(
                      o['location'].isEmpty ? 'చోటు తెలియదు' : o['location'],
                      style: const TextStyle(
                        color: purple,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      [
                        o['status'],
                        o['due'],
                        o.balance == null
                            ? 'ధర లేదు'
                            : 'బాకీ ₹${rupees(o.balance!)}',
                      ].where((v) => v.isNotEmpty).join(' · '),
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'ఎక్కడ ఉంది?',
                onPressed: () => readOut(context, ai, o.whereText),
                icon: const Icon(Icons.volume_up_rounded, color: purple),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final results = shown;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'కుట్టు పుస్తకం',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          TextButton.icon(
            onPressed: busy ? null : mode,
            icon: Icon(
              ai.cloud ? Icons.cloud_done : Icons.phone_android,
              size: 18,
            ),
            label: Text(ai.cloud ? 'Sarvam ON' : 'Sarvam OFF'),
          ),
        ],
      ),
      body: SafeArea(
        child: AbsorbPointer(
          absorbing: busy,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 30),
            children: [
              Container(
                decoration: BoxDecoration(
                  color: ink,
                  borderRadius: BorderRadius.circular(25),
                ),
                child: InkWell(
                  onTap: command,
                  child: Padding(
                    padding: const EdgeInsets.all(19),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          radius: 31,
                          backgroundColor: Color(0xffffbb9a),
                          child: Icon(Icons.mic_rounded, color: ink, size: 35),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                busy ? 'ఒక్క నిమిషం…' : 'నొక్కి మాట్లాడండి',
                                style: const TextStyle(
                                  fontSize: 21,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const Text(
                                '“కొత్త ఆర్డర్”  •  “బ్లౌజ్ ఎక్కడ?”',
                                style: TextStyle(color: mist),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (busy) const LinearProgressIndicator(),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => open(),
                      icon: const Icon(Icons.add),
                      label: const Text('కొత్త ఆర్డర్'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () => open(null, '', 'photo'),
                      icon: const Icon(Icons.add_a_photo_outlined),
                      label: const Text('కొలతల ఫోటో'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: mist,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    metric('బాకీలు', '₹${rupees(summary.outstanding)}'),
                    metric('పని మిగిలింది', '${summary.pending}'),
                    metric('ధర లేదు', '${summary.unknown}'),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => readOut(context, ai, summary.report),
                icon: const Icon(Icons.volume_up),
                label: Text('${summary.people} ఖాతాల్లో బాకీ · లెక్క వినండి'),
              ),
              TextField(
                controller: search,
                onChanged: (_) => setState(() {
                  heard = '';
                  answer = null;
                  if (filter == 'ఖాతా') filter = 'అన్నీ';
                }),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: 'పేరు, ఫోన్, ట్యాగ్ లేదా కవర్',
                  suffixIcon: IconButton(
                    onPressed: () => setState(() {
                      search.clear();
                      answer = null;
                      heard = '';
                      filter = 'అన్నీ';
                    }),
                    icon: const Icon(Icons.close),
                  ),
                ),
              ),
              if (heard.isNotEmpty) Text('$heard\nమాటలు సరిచూడండి'),
              if (answer != null)
                Card(
                  color: mist,
                  child: ListTile(
                    title: Text(answer!.message),
                    trailing: IconButton(
                      onPressed: () => readOut(context, ai, answer!.message),
                      icon: const Icon(Icons.volume_up),
                    ),
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '$filter · ${results.length}  |  కవర్ సరిచూడండి',
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      filter = 'అన్నీ';
                      answer = null;
                      search.clear();
                      heard = '';
                    }),
                    child: const Text('అన్నీ'),
                  ),
                ],
              ),
              if (results.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      orders.isEmpty
                          ? 'మొదటి ఆర్డర్ తీసుకోండి'
                          : 'ఆర్డర్లు లేవు',
                    ),
                  ),
                ),
              if (filter == 'బాకీలు')
                for (final id in results.map((o) => o.customer).toSet()) ...[
                  Text(
                    '${results.firstWhere((o) => o.customer == id)['name']} · ₹${rupees(results.where((o) => o.customer == id).fold<int>(0, (s, o) => s + o.balance!))}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  ...results.where((o) => o.customer == id).map(tile),
                ]
              else
                ...results.map(tile),
              const Center(
                child: Text(
                  'డెమో వివరాలు మాత్రమే · Synthetic data only',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
