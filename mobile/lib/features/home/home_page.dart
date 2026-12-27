import 'conversation_panel.dart';
import '../../models/conversation.dart';
import 'package:tailor_book/l10n/messages.dart';
import 'dart:convert';
import 'order_card.dart';
import 'ledger_header.dart';
import 'package:flutter/material.dart';
import '../../services/assistant.dart';
import '../../storage/book.dart';
import '../../models/order.dart';
import '../../models/search.dart';
import '../../models/questions.dart';
import '../orders/order_page.dart';
import '../../widgets/theme.dart';

import '../setup/settings_page.dart';
import '../../storage/profile.dart';

enum Filter { all, unpaid, pending, unpriced }

class Home extends StatefulWidget {
  final Book book;
  final List<Order> initial;
  final Profile? profile;
  final ValueChanged<Profile>? onProfile;
  final VoidCallback? reload;
  const Home(
    this.book,
    this.initial, {
    super.key,
    this.profile,
    this.onProfile,
    this.reload,
  });
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  late List<Order> orders = widget.initial;
  final ai = Assistant();
  final conversation = Conversation();
  final history = <String>[];
  final scroll = ScrollController();
  final search = TextEditingController();
  Filter filter = Filter.all;
  String heard = '';
  bool busy = false;
  Answer? answer;
  late Summary summary = Summary(orders);
  late SearchIndex index = SearchIndex(orders);
  List<Order> get shown {
    if (answer != null) return answer!.orders;
    final rows = index.search(search.text);
    return switch (filter) {
      Filter.unpaid => rows.where((o) => (o.balance ?? 0) > 0).toList(),
      Filter.pending => rows.where((o) => o.open).toList(),
      Filter.unpriced => rows.where((o) => o.total == null).toList(),
      _ => rows,
    };
  }

  String filterLabel(Filter f) =>
      [Msg.all, Msg.outstanding, Msg.pending, Msg.missing][f.index];
  @override
  void dispose() {
    ai.bridge.disconnect();
    scroll.dispose();
    ai.stop();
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
      late List<Order> latest;
      try {
        latest = await widget.book.read();
      } catch (_) {
        if (mounted) widget.reload?.call();
        return;
      }
      if (!mounted) return;
      setState(() {
        orders = latest;
        summary = Summary(orders);
        index = SearchIndex(orders);
        clearThread();
        filter = Filter.all;
        search.clear();
      });
    }
  }

  Future<void> settings() async {
    await ai.stop();
    if (!mounted) return;
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (c) => SettingsPage(
          widget.book,
          () => Navigator.pop(c, true),
          current: widget.profile!,
          onProfile: (p) {
            setState(() {});
            widget.onProfile?.call(p);
          },
        ),
      ),
    );
    if (changed == true && mounted) widget.reload?.call();
  }

  Future<void> mode() async {
    if (ai.cloud) {
      ai.bridge.disconnect();
      setState(() => ai.cloud = false);
      await ai.stop();
      return;
    }
    final key = await showDialog<String>(
      context: context,
      builder: (_) => const _SessionKey(),
    );
    if (!mounted || key == null) return;
    ai.bridge.connect(key);
    setState(() => ai.cloud = true);
  }

  void clearThread() {
    answer = null;
    conversation.reset();
    history.clear();
    heard = '';
  }

  Future<void> choose(Order o) async {
    if (busy) return;
    final result = conversation.select(o);
    setState(() => answer = result);
    await readOut(context, ai, result.message);
  }

  Future<void> typeQuestion() async {
    await ai.stop();
    if (!mounted) return;
    final question = await ask(context, askBook, multiline: true);
    if (mounted && question != null && question.isNotEmpty) {
      await command(question);
    }
  }

  Future<void> command([String? typed]) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final words = typed ?? await ai.hear(context);
      if (!mounted || words == null || words.trim().isEmpty) return;
      if (words.length > Bridge.maxText) {
        message(context, Msg.retry);
        return;
      }
      if (wantsNew(words)) {
        setState(clearThread);
        await open(null, words);
        return;
      }
      Map? route;
      String source = typed != null
          ? Msg.typed
          : ai.cloud
          ? 'Saaras'
          : Msg.device;
      if (ai.cloud) {
        try {
          route =
              jsonDecode(
                    await ai.api('question', {
                      'note': words,
                      'previous': conversation.previous.name,
                    }),
                  )
                  as Map;
          source += ' + 105B';
        } catch (_) {
          source += tr(
            ' · AI అందుబాటులో లేదు, ఫోన్‌లో వెతికాను',
            ' · AI unavailable, local lookup',
            ' · AI उपलब्ध नहीं, स्थानीय खोज',
          );
        }
      }
      if (!mounted) return;
      var result = conversation.ask(orders, words, route: route);
      if (result.orders.isEmpty &&
          !result.global &&
          ai.cloud &&
          RegExp('[ఀ-౿ऀ-ॿ]').hasMatch(words)) {
        try {
          final translated = await ai.api('translate', {
            'note': words,
            'language': 'en-IN',
          });
          if (!mounted) return;
          final retry = conversation.ask(orders, translated);
          if (retry.orders.isNotEmpty && !retry.global) {
            result = retry;
            source += ' + Mayura · $translated';
          } else {
            conversation.reset();
          }
        } catch (_) {
          if (mounted) message(context, Msg.noTranslation);
        }
      }
      if (!mounted) return;
      setState(() {
        if (answer != null) history.add('$heard\n${answer!.message}');
        if (history.length > 5) history.removeAt(0);
        heard = '$source · $words';
        filter = Filter.all;
        search.clear();
        answer = result;
      });
      if (scroll.hasClients) scroll.jumpTo(0);
      await readOut(context, ai, result.message);
    } catch (e) {
      if (mounted) {
        message(context, e is BridgeError ? e.message : Msg.micFailed);
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget metric(Filter key, String value) => Expanded(
    child: InkWell(
      onTap: () {
        setState(() {
          filter = filter == key ? Filter.all : key;
          clearThread();
          search.clear();
        });
        if (filter == Filter.unpaid) readOut(context, ai, summary.report);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
        decoration: BoxDecoration(
          color: filter == key ? const Color(0xff33645a) : null,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            FittedBox(
              child: Text(
                value,
                style: TextStyle(
                  color: key == Filter.unpaid ? apricot : Colors.white,
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              filterLabel(key),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: mint,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final results = shown;
    final rows = <Object>[];
    if (filter == Filter.unpaid) {
      for (final account in groupAccounts(results)) {
        rows.add(account);
        rows.addAll(account.rows);
      }
    } else {
      rows.addAll(results);
    }
    return Scaffold(
      bottomNavigationBar: ActionDock(
        speak: busy ? null : command,
        create: busy ? null : () => open(),
        busy: busy,
      ),
      appBar: AppBar(
        title: Text(
          widget.profile == null ? tr('ఆర్డర్లు', 'Orders', 'ऑर्डर') : Msg.app,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: askBook,
            icon: const Icon(Icons.chat_bubble_outline_rounded),
            onPressed: busy ? null : typeQuestion,
          ),
          if (MediaQuery.sizeOf(context).width < 440 ||
              MediaQuery.textScalerOf(context).scale(16) > 20)
            IconButton(
              tooltip: ai.cloud ? 'Sarvam ON' : 'Sarvam OFF',
              onPressed: busy ? null : mode,
              icon: Icon(ai.cloud ? Icons.cloud_done : Icons.cloud_off),
            )
          else
            TextButton.icon(
              onPressed: busy ? null : mode,
              icon: Icon(
                ai.cloud ? Icons.cloud_done : Icons.phone_android,
                size: 18,
              ),
              label: Text(ai.cloud ? 'Sarvam ON' : 'Sarvam OFF'),
            ),
          if (widget.profile != null)
            IconButton(
              tooltip: tr('సెట్టింగులు', 'Settings', 'सेटिंग्स'),
              onPressed: busy ? null : settings,
              icon: const Icon(Icons.tune_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: AbsorbPointer(
          absorbing: busy,
          child: CustomScrollView(
            controller: scroll,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                sliver: SliverList.list(
                  children: [
                    if (answer == null)
                      LedgerHeader(
                        name: widget.profile?.name ?? '',
                        listen: () => readOut(context, ai, summary.report),
                        metrics: Row(
                          children: [
                            metric(
                              Filter.unpaid,
                              '₹${rupees(summary.outstanding)}',
                            ),
                            metric(Filter.pending, '${summary.pending}'),
                            metric(Filter.unpriced, '${summary.unknown}'),
                          ],
                        ),
                      ),
                    if (answer != null)
                      ConversationPanel(
                        heard: heard,
                        answer: answer!,
                        history: history,
                        select: choose,
                        replay: () => readOut(context, ai, answer!.message),
                        close: () {
                          ai.stop();
                          setState(clearThread);
                        },
                      ),
                    if (busy && ModalRoute.of(context)?.isCurrent == true)
                      const LinearProgressIndicator(),
                    const SizedBox(height: 18),
                    if (answer == null)
                      TextField(
                        controller: search,
                        onChanged: (_) => setState(() {
                          heard = '';
                          clearThread();
                        }),
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search),
                          hintText: Msg.search,
                          suffixIcon: search.text.isEmpty
                              ? IconButton(
                                  tooltip: Msg.notePhoto,
                                  onPressed: () => open(null, '', 'photo'),
                                  icon: const Icon(
                                    Icons.add_a_photo_outlined,
                                    color: pine,
                                  ),
                                )
                              : IconButton(
                                  tooltip: tr(
                                    "వెతుకులాట తీసేయండి",
                                    "Clear search",
                                    "खोज हटाएँ",
                                  ),
                                  onPressed: () => setState(() {
                                    search.clear();
                                    clearThread();
                                    heard = '';
                                    filter = Filter.all;
                                  }),
                                  icon: const Icon(Icons.close),
                                ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            [
                              if (answer != null)
                                tr(
                                  'సంబంధిత ఆర్డర్లు',
                                  'Matching orders',
                                  'मिलते ऑर्डर',
                                )
                              else if (filter == Filter.all)
                                tr('ఆర్డర్లు', 'Orders', 'ऑर्डर')
                              else
                                filterLabel(filter),
                              '${results.length}',
                            ].join('  ·  '),
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              color: ink,
                            ),
                          ),
                        ),
                        if (filter != Filter.all ||
                            search.text.isNotEmpty ||
                            answer != null)
                          TextButton(
                            onPressed: () => setState(() {
                              filter = Filter.all;
                              clearThread();
                              search.clear();
                            }),
                            child: Text(Msg.all),
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.fromLTRB(0, 14, 48, 14),
                            child: Text(
                              Msg.outstanding,
                              style: const TextStyle(
                                color: muted,
                                fontSize: 14,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (answer != null)
                      Text(Msg.compare, style: const TextStyle(color: muted)),
                    if (results.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            orders.isEmpty ? Msg.empty : Msg.noOrders,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
                sliver: SliverList.builder(
                  itemCount: rows.length,
                  itemBuilder: (context, i) {
                    final v = rows[i];
                    if (v is Account) {
                      return Text(
                        '${v.rows.first['name']} · ₹${rupees(v.due)}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      );
                    }
                    final o = v as Order;
                    return OrderCard(
                      o,
                      open: () => open(o),
                      speak: () => readOut(context, ai, o.whereText),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SessionKey extends StatefulWidget {
  const _SessionKey();
  @override
  State<_SessionKey> createState() => _SessionKeyState();
}

class _SessionKeyState extends State<_SessionKey> {
  final entry = TextEditingController();
  bool invalid = false;
  @override
  void dispose() {
    entry.clear();
    entry.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Sarvam AI'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(Msg.consent),
        const SizedBox(height: 16),
        TextField(
          controller: entry,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          enableIMEPersonalizedLearning: false,
          autofillHints: null,
          decoration: InputDecoration(
            labelText: 'Sarvam API key',
            errorText: invalid
                ? tr('కీ తనిఖీ చేయండి', 'Check key format', 'कुंजी जाँचें')
                : null,
          ),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
      ),
      FilledButton(
        onPressed: () {
          final key = entry.text.trim();
          if (!Bridge.validKey(key)) {
            setState(() => invalid = true);
            return;
          }
          Navigator.pop(context, key);
        },
        child: Text(Msg.allow),
      ),
    ],
  );
}
