import '../../services/photos.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../l10n/messages.dart';
import '../../models/order.dart';
import '../../models/questions.dart';
import '../../models/search.dart';
import '../../services/assistant.dart';
import '../../widgets/order_widgets.dart';
import 'draft.dart';
import 'measurement_mic.dart';

enum _Step { customer, number, name, photo, measurements, bag, identity, price }

class IntakeSheet extends StatefulWidget {
  final OrderDraft editor;
  const IntakeSheet(this.editor, {super.key});
  @override
  State<IntakeSheet> createState() => _IntakeState();
}

class _IntakeState extends State<IntakeSheet> {
  OrderDraft get editor => widget.editor;
  Assistant get ai => editor.ai;
  Order get order => editor.o;
  final phone = TextEditingController(), scroll = ScrollController();
  _Step step = _Step.customer;
  PhotoReading? printOption;
  String problem = '', evidence = '', hint = '', busy = '';
  bool get locked => busy.isNotEmpty;
  String get title => switch (step) {
    _Step.customer => Msg.choose,
    _Step.number => Msg.number,
    _Step.name => Msg.customerName,
    _Step.photo => Msg.photo,
    _Step.measurements => Msg.correct,
    _Step.bag => Msg.takeBag,
    _Step.identity => Msg.rightBag,
    _Step.price => Msg.howMuch,
  };
  String get instruction => switch (step) {
    _Step.customer => Msg.chooseHint,
    _Step.number => Msg.enterHint,
    _Step.name => Msg.sayName,
    _Step.photo => tr(
      '${order['name']}. మైక్ నొక్కి కొలత చెప్పండి లేదా ఫోటో తీయండి.',
      '${order['name']}. Tap the mic to say a measurement or take a photo.',
      '${order['name']}। माइक दबाकर नाप बोलें या फोटो लें।',
    ),
    _Step.measurements => tr(
      'కొలతలు ${Msg.check}. ${order['measurements']}. సరైనవైతే ఓకే చెప్పండి.',
      'Check the measurements. ${order['measurements']}. Say OK if correct.',
      'नाप जाँचें। ${order['measurements']}। सही हो तो ओके बोलें।',
    ),
    _Step.bag => Msg.takeHint,
    _Step.identity =>
      order['cover'].isEmpty
          ? Msg.noMarks
          : tr(
              'కవర్ గుర్తులు ${Msg.check}. ${order['cover']}. సరైనవైతే ఓకే చెప్పండి.',
              'Check the bag description. ${order['cover']}. Say OK if correct.',
              'थैली जाँचें। ${order['cover']}। सही हो तो ओके बोलें।',
            ),
    _Step.price => Msg.priceHint,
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
      busy = Msg.moment;
    });
    try {
      await ai.stop();
      if (mounted) await action();
    } on BridgeError catch (e) {
      if (mounted) setState(() => problem = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => problem = Msg.retry);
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
    setState(() => busy = Msg.listening);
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
      'contact|संपर्क|కాంటాక్ట్|ఫోన్ బుక్',
      caseSensitive: false,
    ).hasMatch(text)) {
      await chooseContact();
    } else {
      setState(() => problem = Msg.contactHint);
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
      setState(() => problem = Msg.numberError);
      return;
    }
    order.f['phone'] = value;
    editor.insert = true;
    editor.record(Msg.device, value);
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
      setState(() => problem = Msg.nameError);
      return;
    }
    order.f['name'] = name;
    editor.record(mic ? editor.voice : Msg.plainName, text);
    prompt(_Step.photo);
  }

  Future<void> capture(bool bag, ImageSource from) async {
    final file = await ai.pick(from);
    if (!mounted || file == null) return;
    final key = bag ? 'bagPhoto' : 'notePhoto';
    order.f[key] = file.path;
    editor.pendingPhotos.add(key);
    editor.record(bag ? Msg.bagPhoto : Msg.notePhoto, Msg.check);
    setState(() => busy = Msg.reading);
    change(bag ? _Step.identity : _Step.measurements);
    final field = bag ? 'cover' : 'measurements';
    order.f.remove(field);
    printOption = null;
    if (!bag) order.f.remove('raw');
    final reading = await readPhoto(ai, file.path, bag);
    if (!mounted) return;
    if (!bag) order.f['raw'] = reading.raw;
    if (bag && reading.lettering.isNotEmpty) printOption = reading;
    order.f[field] = reading.suggestion;
    editor.record(reading.source, reading.raw);
    setState(() {
      evidence = reading.source;
      hint = reading.warning;
    });
    readOut(
      context,
      ai,
      reading.suggestion.isEmpty
          ? reading.warning
          : bag
          ? reading.suggestion
          : instruction,
    );
  }

  Future<void> approve() async {
    final bag = step == _Step.identity;
    final field = bag ? 'cover' : 'measurements';
    if (order[field].trim().isEmpty || order[field].contains('?')) {
      setState(() => problem = Msg.unclear);
      return;
    }
    editor.record(Msg.verified, order[field]);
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
      setState(() => problem = Msg.notApproved);
    }
  }

  Future<void> replace(String key, bool mic) async {
    String? text;
    if (mic && key == 'measurements' && ai.cloud) {
      final result = await ai.dictate(context);
      if (!mounted || result == null) return;
      text = await reviewDictation(context, result);
      if (!mounted || text == null) return;
      editor.record('Dictate', result.evidence);
    } else {
      text = await (mic
          ? listen()
          : ask(
              context,
              labels[key]!,
              value: order[key],
              multiline: key == 'measurements',
              numeric: key == 'total',
            ));
    }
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
        setState(() => problem = Msg.digits);
        return;
      }
    }
    if (isApproval(value)) return;
    order.f[key] = value;
    editor.record(
      mic
          ? (key == 'measurements' && ai.cloud ? 'Dictate' : editor.voice)
          : Msg.typed,
      text,
    );
    if (key == 'measurements' && step == _Step.photo) {
      change(_Step.measurements);
    }
    setState(() {
      evidence = editor.source;
      hint = '${Msg.check} · ${labels[key]}';
    });
    readOut(context, ai, '${Msg.check}. $value');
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
                  Color(0xffdef0e9),
                ),
                foregroundColor: const WidgetStatePropertyAll(
                  Color(0xff075b50),
                ),
              ),
        onPressed: () => task(onTap),
        icon: Icon(icon),
        label: Text(text, textAlign: TextAlign.center),
      ),
    );
  }

  Widget photos(bool bag) => pair(
    action(
      Msg.camera,
      Icons.photo_camera_outlined,
      () => capture(bag, ImageSource.camera),
      primary: true,
    ),
    action(
      Msg.gallery,
      Icons.photo_library_outlined,
      () => capture(bag, ImageSource.gallery),
    ),
  );
  Widget sizesMic() => MeasurementMic(
    ai: ai,
    run: task,

    append: (result) {
      editor.appendMeasurement(result);
      if (step == _Step.photo) change(_Step.measurements);
      setState(() {
        evidence = ai.cloud ? 'Dictate' : Msg.localMic;
        hint = ai.cloud ? result.evidence : Msg.check;
      });
    },
  );
  Widget correction(String k) => pair(
    action(Msg.again, Icons.mic_none, () => replace(k, true)),
    action(Msg.edit, Icons.edit_outlined, () => replace(k, false)),
  );
  List<Widget> review(bool bag) {
    final key = bag ? 'cover' : 'measurements';
    final photoKey = bag ? 'bagPhoto' : 'notePhoto';
    return [
      if (order[photoKey].isNotEmpty) picture(context, order, photoKey),
      if (order[key].isNotEmpty)
        Container(
          margin: const EdgeInsets.symmetric(vertical: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xffdef0e9),
            borderRadius: BorderRadius.circular(16),
          ),
          child: SelectableText(
            order[key],
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          ),
        ),
      if (!bag && order['raw'].isNotEmpty && order['raw'] != order[key])
        ExpansionTile(
          title: Text(Msg.fullText),
          children: [SelectableText(order['raw'])],
        ),
      if (bag && printOption != null)
        OutlinedButton.icon(
          icon: const Icon(Icons.add),
          label: Text(Msg.addPrint(printOption!.lettering)),
          onPressed: busy.isNotEmpty
              ? null
              : () {
                  final updated = printOption!.withLetters(order[key]);
                  setState(() {
                    order.f[key] = updated;
                    editor.record(Msg.verified, updated);
                    printOption = null;
                  });
                  readOut(context, ai, updated);
                },
        ),
      Text(hint, style: const TextStyle(color: Color(0xff864607))),
      pair(
        action(
          bag ? 'OK' : tr('కొనసాగించండి', 'Continue', 'आगे बढ़ें'),
          Icons.check,
          approve,
          primary: true,
        ),
        action(Msg.approve, Icons.mic, spokenApproval),
      ),
      if (bag)
        correction(key)
      else ...[
        sizesMic(),
        action(Msg.edit, Icons.edit_outlined, () => replace(key, false)),
      ],
      TextButton(
        onPressed: () => prompt(bag ? _Step.bag : _Step.photo),
        child: Text(Msg.retake),
      ),
    ];
  }

  List<Widget> controls() => switch (step) {
    _Step.customer => [
      action(
        Msg.contact,
        Icons.contacts_outlined,
        chooseContact,
        primary: true,
      ),
      action(
        Msg.newCustomer,
        Icons.person_add_alt,
        () async => prompt(_Step.number),
      ),
      action(Msg.speak, Icons.mic, customerByVoice),
    ],
    _Step.number => [
      TextField(
        controller: phone,
        keyboardType: TextInputType.phone,
        autofocus: true,
        style: const TextStyle(fontSize: 22),
        decoration: InputDecoration(
          hintText: Msg.phoneNumber,
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 10),
      action(
        Msg.next,
        Icons.mic,
        () => enterNumber(useMic: true),
        primary: true,
      ),
      action(Msg.typeName, Icons.keyboard, () => enterNumber(useMic: false)),
    ],
    _Step.name => [
      action(Msg.voiceName, Icons.mic, () => nameInput(true), primary: true),
      action(Msg.typeName, Icons.keyboard, () => nameInput(false)),
    ],
    _Step.photo => [
      sizesMic(),
      Text(Msg.oneOrder),
      photos(false),
      action(
        Msg.typeSizes,
        Icons.keyboard,
        () => replace('measurements', false),
      ),
    ],
    _Step.measurements => review(false),
    _Step.bag => [
      Text(Msg.center),
      photos(true),
      action(Msg.skipBag, Icons.arrow_forward, () async => prompt(_Step.price)),
    ],
    _Step.identity => review(true),
    _Step.price => [
      if (order['total'].isNotEmpty)
        Text(
          '₹${order['total']}',
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
        ),
      pair(
        action(Msg.sayPrice, Icons.mic, () => replace('total', true)),
        action(Msg.typePrice, Icons.keyboard, () => replace('total', false)),
      ),
      if (order['location'].isNotEmpty)
        Text('${Msg.location} · ${order['location']}'),
      if (order['garment'].isNotEmpty)
        Text('${Msg.clothes} · ${order['garment']}'),
      pair(
        action(Msg.sayPlace, Icons.mic, () => replace('location', true)),
        action(Msg.clothes, Icons.mic, () => replace('garment', true)),
      ),
      if (phone.text.isNotEmpty)
        CheckboxListTile(
          value: editor.insert,
          onChanged: (v) => setState(() => editor.insert = v!),
          title: Text(Msg.openContacts),
        ),
      action(
        order['total'].isEmpty ? Msg.priceLater : Msg.check,
        Icons.check,
        () async => Navigator.pop(context, 'save'),
        primary: true,
      ),
      TextButton(
        onPressed: () => Navigator.pop(context, 'manual'),
        child: Text(Msg.other),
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
                          '${Msg.newOrder}   $index / 4',
                          style: const TextStyle(
                            color: Color(0xff075b50),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: Msg.listen,
                        onPressed: () => readOut(context, ai, instruction),
                        icon: const Icon(Icons.volume_up_outlined),
                      ),
                      IconButton(
                        tooltip: Msg.details,
                        onPressed: () => Navigator.pop(context, 'manual'),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  LinearProgressIndicator(
                    minHeight: 6,
                    value: locked && ModalRoute.of(context)?.isCurrent == true
                        ? null
                        : index / 4,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  const SizedBox(height: 18),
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
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Keep the mic at a stable list index during the gesture.
                  locked ? Text(busy) : const SizedBox.shrink(),
                  problem.isEmpty
                      ? const SizedBox.shrink()
                      : Text(
                          problem,
                          style: const TextStyle(color: Colors.red),
                        ),
                  if (evidence.isNotEmpty)
                    Text(
                      evidence,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xff526761),
                      ),
                    ),
                  ...controls(),
                  if (step != _Step.price)
                    TextButton(
                      onPressed: () => Navigator.pop(context, 'manual'),
                      child: Text(Msg.manual),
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
