part of 'order_page.dart';

enum _Step { customer, number, name, photo, measurements, bag, identity, price }

class _Intake extends StatefulWidget {
  final _OrderPageState editor;
  const _Intake(this.editor);
  @override
  State<_Intake> createState() => _IntakeState();
}

class _IntakeState extends State<_Intake> {
  _OrderPageState get editor => widget.editor;
  Assistant get ai => editor.ai;
  Order get order => editor.o;
  final phone = TextEditingController(), scroll = ScrollController();
  _Step step = _Step.customer;
  String problem = '', evidence = '', hint = '', busy = '';
  bool get locked => busy.isNotEmpty;
  String get title => switch (step) {
    _Step.customer => 'ఫోన్ నంబర్ ఎంచుకోండి',
    _Step.number => 'ఫోన్ నంబర్ నమోదు చేయండి',
    _Step.name => 'కస్టమర్ పేరు చెప్పండి',
    _Step.photo => 'కొలతల ఫోటో ఇవ్వండి',
    _Step.measurements => 'కొలతలు సరైనవేనా?',
    _Step.bag => 'కవర్ ఫోటో తీయండి',
    _Step.identity => 'కవర్ గుర్తులు సరైనవేనా?',
    _Step.price => 'కుట్టు ధర ఎంత?',
  };
  String get instruction => switch (step) {
    _Step.customer =>
      'ఫోన్ నంబర్ ఎంచుకోండి. లేదా మైక్ నొక్కి కొత్త కస్టమర్ అని చెప్పండి.',
    _Step.number => 'కొత్త కస్టమర్ ఫోన్ నంబర్ నమోదు చేయండి.',
    _Step.name => 'కస్టమర్ పేరు చెప్పండి.',
    _Step.photo =>
      '${order['name']}. ఇప్పుడు కొలతల ఫోటో తీయండి లేదా గ్యాలరీ నుంచి ఎంచుకోండి.',
    _Step.measurements =>
      'కొలతలు సరిచూడండి. ${order['measurements']}. సరైనవైతే ఓకే చెప్పండి.',
    _Step.bag => 'వాళ్లు తెచ్చిన కవర్ ఫోటో తీయండి. గుర్తులు కనిపించేలా చూడండి.',
    _Step.identity =>
      order['cover'].isEmpty
          ? 'గుర్తులు చదవలేకపోయాను. కవర్ రంగు, గుర్తులు చెప్పండి.'
          : 'కవర్ గుర్తులు సరిచూడండి. ${order['cover']}. సరైనవైతే ఓకే చెప్పండి.',
    _Step.price =>
      'కుట్టు ధర చెప్పండి. ఇంకా నిర్ణయించకపోతే తర్వాత నమోదు చేయండి.',
  };
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) readOut(context, ai, instruction);
    });
  }

  @override
  void dispose() {
    phone.dispose();
    scroll.dispose();
    super.dispose();
  }

  Future<void> task(Future<void> Function() action) async {
    if (locked) return;
    setState(() {
      problem = '';
      busy = 'ఒక్క క్షణం…';
    });
    try {
      await ai.stop();
      if (mounted) await action();
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              problem = 'పూర్తి కాలేదు. మళ్ళీ ప్రయత్నించండి లేదా టైప్ చేయండి.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = '');
    }
  }

  void change(_Step next) {
    FocusScope.of(context).unfocus();
    setState(() {
      step = next;
      problem = '';
      hint = '';
      evidence = '';
    });
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  void prompt(_Step next) {
    change(next);
    readOut(context, ai, instruction);
  }

  Future<String?> listen() async {
    setState(() => busy = 'వింటున్నాను…');
    final value = await ai.hear(context);
    if (!mounted || value == null || value.trim().isEmpty) return null;
    setState(() => evidence = '${editor.voice} · $value');
    return value.trim();
  }

  Future<void> customerByVoice() async {
    final text = await listen();
    if (text == null) return;
    if (isNewCustomer(text)) {
      prompt(_Step.number);
    } else if (RegExp(
      'contact|కాంటాక్ట్|ఫోన్ బుక్',
      caseSensitive: false,
    ).hasMatch(text)) {
      await chooseContact();
    } else {
      setState(() => problem = 'కొత్త కస్టమర్ లేదా కాంటాక్ట్ అని చెప్పండి.');
    }
  }

  Future<void> chooseContact() async {
    final list = await device.invokeListMethod('contact');
    if (!mounted || list == null) return;
    final number = (list[1] ?? '').toString();
    final name = (list[0] ?? '').toString().trim();
    if (!validPhone(number)) {
      prompt(_Step.number);
      return;
    }
    order.f['phone'] = number;
    order.f['name'] = name;
    editor.insert = false;
    editor.record('Contacts', '$name · $number');
    prompt(name.isEmpty ? _Step.name : _Step.photo);
  }

  bool validPhone(String s) =>
      RegExp(r'^[+0-9() -]+$').hasMatch(digits(s)) &&
      RegExp(r'^\d{5,15}$').hasMatch(phoneId(s));
  Future<void> enterNumber({required bool useMic}) async {
    final value = phone.text.trim();
    if (!validPhone(value)) {
      setState(() => problem = 'నంబర్ సరిచూడండి');
      return;
    }
    order.f['phone'] = value;
    editor.insert = true;
    editor.record('ఫోన్', value);
    change(_Step.name);
    if (useMic) {
      await readOut(context, ai, instruction);
      await ai.finishPrompt();
      if (mounted) await nameInput(true);
    } else {
      await nameInput(false);
    }
  }

  Future<void> nameInput(bool mic) async {
    final text = await (mic
        ? listen()
        : ask(context, title, value: order['name']));
    if (!mounted || text == null || text.isEmpty) return;
    final name = localFields(text)['name'] ?? text;
    if (isApproval(name) || isNewCustomer(name) || name.contains('?')) {
      setState(() => problem = 'పేరు మళ్ళీ చెప్పండి');
      return;
    }
    order.f['name'] = name;
    editor.record(mic ? editor.voice : 'పేరు', text);
    prompt(_Step.photo);
  }

  Future<void> capture(bool bag, ImageSource from) async {
    final file = await ai.pick(from);
    if (!mounted || file == null) return;
    final key = bag ? 'bagPhoto' : 'notePhoto';
    order.f[key] = file.path;
    editor.pendingPhotos.add(key);
    editor.record(bag ? 'కవర్ ఫోటో' : 'కొలతల ఫోటో', 'సరిచూడండి');
    setState(() => busy = 'ఫోటో చదువుతున్నాను…');
    if (bag) {
      order.f.remove('cover');
      change(_Step.identity);
      final scan = await device.invokeListMethod<String>('scan', file.path);
      if (!mounted || scan == null) return;
      final clues = [
        scan[0],
        scan[1].trim(),
      ].where((e) => e.isNotEmpty).join(' · ');
      order.f['cover'] = clues;
      editor.record('ఫోన్ · రంగు + ML Kit', clues);
      setState(() {
        evidence = 'ఫోన్ · రంగు + ML Kit';
        hint = [
          if (scan[0].isEmpty) 'రంగు స్పష్టంగా లేదు.',
          if (scan[1].trim().isEmpty) 'అక్షరాలు కనిపించలేదు.',
          'ఫోటోతో పోల్చి సరిచూడండి.',
        ].join(' ');
      });
    } else {
      order.f.remove('raw');
      order.f.remove('measurements');
      change(_Step.measurements);
      String text = '', from = 'ML Kit · Latin', warning = '';
      if (ai.cloud) {
        try {
          text = await ai.sendFile(File(file.path), true);
          from = 'Document AI';
        } catch (_) {
          warning =
              'Document AI చదవలేదు. ఇంగ్లీష్ అక్షరాలు మాత్రమే ప్రయత్నించాను.';
        }
      }
      if (text.isEmpty) {
        final scan = await device.invokeListMethod<String>('scan', file.path);
        text = scan?[1].trim() ?? '';
      }
      if (!mounted) return;
      if (text.isEmpty) {
        prompt(_Step.photo);
        setState(
          () =>
              problem = 'కొలతలు కనిపించలేదు. మళ్ళీ ఫోటో తీయండి లేదా చెప్పండి.',
        );
        return;
      }
      order.f['raw'] = text;
      String measurements = localFields(text)['measurements'] ?? text;
      if (ai.cloud && text.length <= 1000) {
        try {
          final result = jsonDecode(await ai.api('draft', {'note': text}));
          final proposed = result['fields']['measurements'];
          if (proposed is String &&
              proposed.isNotEmpty &&
              text.contains(proposed)) {
            measurements = proposed;
            from += ' + 105B';
          }
          if (result['rejected'] == true) {
            warning += ' కొన్ని వివరాలు అస్పష్టంగా ఉన్నాయి.';
          }
          if (result['warning'] is String) warning += ' ${result['warning']}';
        } catch (_) {
          warning += ' అసలు టెక్స్ట్ సరిచూడండి.';
        }
      }
      if (!mounted) return;
      // The measurement photo is never allowed to change the chosen customer or money.
      order.f['measurements'] = measurements;
      editor.record(from, text);
      setState(() {
        evidence = from;
        hint = '$warning కొలతలు, యూనిట్లు ఫోటోతో పోల్చండి.';
      });
    }
    if (mounted) readOut(context, ai, instruction);
  }

  Future<void> approve() async {
    final bag = step == _Step.identity;
    final field = bag ? 'cover' : 'measurements';
    if (order[field].trim().isEmpty || order[field].contains('?')) {
      setState(() => problem = 'అస్పష్టమైన వివరాలు సరిచేయండి.');
      return;
    }
    editor.record('సరిచూశాను', order[field]);
    if (bag) {
      prompt(_Step.price);
      return;
    }
    change(_Step.bag);
    await readOut(context, ai, instruction);
    await ai.finishPrompt();
    if (mounted &&
        ModalRoute.of(context)?.isCurrent == true &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      await capture(true, ImageSource.camera);
    }
  }

  Future<void> spokenApproval() async {
    final text = await listen();
    if (text == null) return;
    if (isApproval(text)) {
      await approve();
    } else {
      setState(
        () => problem = 'ఓకే అని వినిపించలేదు. మార్చాలంటే సవరించండి నొక్కండి.',
      );
    }
  }

  Future<void> replace(String key, bool mic) async {
    final text = await (mic
        ? listen()
        : ask(
            context,
            labels[key]!,
            value: order[key],
            multiline: key == 'measurements',
            numeric: key == 'total',
          ));
    if (!mounted || text == null || text.isEmpty) return;
    var value = localFields(text)[key] ?? text;
    if (key == 'total') {
      value = value
          .replaceFirst(
            RegExp(r'\s*(రూపాయలు|rupees|రూ)\.?$', caseSensitive: false),
            '',
          )
          .trim();
      if (amount(value) == null) {
        setState(() => problem = 'ధర అంకెల్లో నమోదు చేయండి');
        return;
      }
    }
    if (isApproval(value)) return;
    order.f[key] = value;
    editor.record(mic ? editor.voice : 'టైప్', text);
    if (key == 'measurements' && step == _Step.photo) {
      change(_Step.measurements);
    }
    setState(() {
      evidence = editor.source;
      hint = 'సరిచూడండి · ${labels[key]}';
    });
    readOut(context, ai, 'సరిచూడండి. $value');
  }

  Widget action(
    String text,
    IconData icon,
    Future<void> Function() onTap, {
    bool primary = false,
  }) {
    final style = FilledButton.styleFrom(
      minimumSize: const Size(0, 54),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: FilledButton.icon(
        style: primary
            ? style
            : style.copyWith(
                backgroundColor: const WidgetStatePropertyAll(
                  Color(0xffeee9ff),
                ),
                foregroundColor: const WidgetStatePropertyAll(
                  Color(0xff402c82),
                ),
              ),
        onPressed: () => task(onTap),
        icon: Icon(icon),
        label: Text(text, textAlign: TextAlign.center),
      ),
    );
  }

  Widget photos(bool bag) => editor.pair(
    action(
      'కెమెరా',
      Icons.photo_camera_outlined,
      () => capture(bag, ImageSource.camera),
      primary: true,
    ),
    action(
      'గ్యాలరీ',
      Icons.photo_library_outlined,
      () => capture(bag, ImageSource.gallery),
    ),
  );
  Widget correction(String k) => editor.pair(
    action('మళ్ళీ చెప్పండి', Icons.mic_none, () => replace(k, true)),
    action('సవరించండి', Icons.edit_outlined, () => replace(k, false)),
  );
  List<Widget> review(bool bag) {
    final key = bag ? 'cover' : 'measurements';
    final photoKey = bag ? 'bagPhoto' : 'notePhoto';
    return [
      if (order[photoKey].isNotEmpty) editor.picture(photoKey),
      if (order[key].isNotEmpty)
        Container(
          margin: const EdgeInsets.symmetric(vertical: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xfff2efff),
            borderRadius: BorderRadius.circular(16),
          ),
          child: SelectableText(
            order[key],
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          ),
        ),
      if (!bag && order['raw'].isNotEmpty && order['raw'] != order[key])
        ExpansionTile(
          title: const Text('ఫోటోలో చదివిన పూర్తి టెక్స్ట్'),
          children: [SelectableText(order['raw'])],
        ),
      Text(hint, style: const TextStyle(color: Color(0xff864607))),
      editor.pair(
        action('OK', Icons.check, approve, primary: true),
        action('OK చెప్పండి', Icons.mic, spokenApproval),
      ),
      correction(key),
      TextButton(
        onPressed: () => prompt(bag ? _Step.bag : _Step.photo),
        child: const Text('మళ్ళీ ఫోటో తీయండి'),
      ),
    ];
  }

  List<Widget> controls() => switch (step) {
    _Step.customer => [
      action(
        'కాంటాక్ట్',
        Icons.contacts_outlined,
        chooseContact,
        primary: true,
      ),
      action(
        'కొత్త కస్టమర్',
        Icons.person_add_alt,
        () async => prompt(_Step.number),
      ),
      action('చెప్పండి', Icons.mic, customerByVoice),
    ],
    _Step.number => [
      TextField(
        controller: phone,
        keyboardType: TextInputType.phone,
        autofocus: true,
        style: const TextStyle(fontSize: 22),
        decoration: const InputDecoration(
          hintText: 'ఫోన్ నంబర్',
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 10),
      action(
        'తర్వాత · పేరు చెప్పండి',
        Icons.mic,
        () => enterNumber(useMic: true),
        primary: true,
      ),
      action(
        'పేరు టైప్ చేయండి',
        Icons.keyboard,
        () => enterNumber(useMic: false),
      ),
    ],
    _Step.name => [
      action('పేరు చెప్పండి', Icons.mic, () => nameInput(true), primary: true),
      action('పేరు టైప్ చేయండి', Icons.keyboard, () => nameInput(false)),
    ],
    _Step.photo => [
      const Text('ఒకే ఆర్డర్ కొలతలు స్పష్టంగా కనిపించేలా చూడండి.'),
      photos(false),
      action(
        'ఫోటో లేదు · కొలతలు చెప్పండి',
        Icons.mic,
        () => replace('measurements', true),
      ),
      action(
        'కొలతలు టైప్ చేయండి',
        Icons.keyboard,
        () => replace('measurements', false),
      ),
    ],
    _Step.measurements => review(false),
    _Step.bag => [
      const Text('కవర్ మధ్యలో ఉంచండి. రంగు, పైనున్న అక్షరాలు కనిపించాలి.'),
      photos(true),
      action(
        'కవర్ లేదు · తర్వాత',
        Icons.arrow_forward,
        () async => prompt(_Step.price),
      ),
    ],
    _Step.identity => review(true),
    _Step.price => [
      if (order['total'].isNotEmpty)
        Text(
          '₹${order['total']}',
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
        ),
      editor.pair(
        action('ధర చెప్పండి', Icons.mic, () => replace('total', true)),
        action('ధర టైప్', Icons.keyboard, () => replace('total', false)),
      ),
      if (order['location'].isNotEmpty) Text('చోటు · ${order['location']}'),
      if (order['garment'].isNotEmpty) Text('దుస్తులు · ${order['garment']}'),
      editor.pair(
        action('చోటు చెప్పండి', Icons.mic, () => replace('location', true)),
        action('దుస్తులు', Icons.mic, () => replace('garment', true)),
      ),
      if (phone.text.isNotEmpty)
        CheckboxListTile(
          value: editor.insert,
          onChanged: (v) => setState(() => editor.insert = v!),
          title: const Text('సేవ్ తర్వాత Contacts తెరవండి'),
        ),
      action(
        order['total'].isEmpty ? 'ధర తర్వాత · సరిచూడండి' : 'సరిచూడండి',
        Icons.check,
        () async => Navigator.pop(context, 'save'),
        primary: true,
      ),
      TextButton(
        onPressed: () => Navigator.pop(context, 'manual'),
        child: const Text('అడ్వాన్స్, తేదీ, ఇతర వివరాలు'),
      ),
    ],
  };
  @override
  Widget build(BuildContext context) {
    final index = switch (step) {
      _Step.customer || _Step.number || _Step.name => 1,
      _Step.photo || _Step.measurements => 2,
      _Step.bag || _Step.identity => 3,
      _Step.price => 4,
    };
    return PopScope(
      canPop: !locked,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .90,
            ),
            child: AbsorbPointer(
              absorbing: locked,
              child: ListView(
                controller: scroll,
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'కొత్త ఆర్డర్   $index / 4',
                          style: const TextStyle(
                            color: Color(0xff5d43bb),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'వినండి',
                        onPressed: () => readOut(context, ai, instruction),
                        icon: const Icon(Icons.volume_up_outlined),
                      ),
                      IconButton(
                        tooltip: 'వివరాలు',
                        onPressed: () => Navigator.pop(context, 'manual'),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  LinearProgressIndicator(
                    value: locked ? null : index / 4,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  const SizedBox(height: 14),
                  if (order['phone'].isNotEmpty)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(order['name']),
                      subtitle: Text(order['phone']),
                      trailing: IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => task(() => nameInput(false)),
                      ),
                    ),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (locked) Text(busy),
                  if (problem.isNotEmpty)
                    Text(problem, style: const TextStyle(color: Colors.red)),
                  if (evidence.isNotEmpty)
                    Text(
                      evidence,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xff655987),
                      ),
                    ),
                  ...controls(),
                  if (step != _Step.price)
                    TextButton(
                      onPressed: () => Navigator.pop(context, 'manual'),
                      child: const Text('నేనే నమోదు చేస్తాను'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
