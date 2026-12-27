import 'package:flutter/material.dart';
import '../l10n/messages.dart';

void message(BuildContext c, String s) {
  if (c.mounted) {
    ScaffoldMessenger.of(c)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(s)));
  }
}

Future<String?> ask(
  BuildContext c,
  String title, {
  String value = '',
  bool numeric = false,
  bool multiline = false,
}) async {
  var input = value;
  return showDialog<String>(
    context: c,
    builder: (ctx) => AlertDialog(
      scrollable: true,
      title: Text(title),
      content: TextFormField(
        initialValue: value,
        autofocus: true,
        keyboardType: numeric
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.multiline,
        minLines: multiline ? 3 : 1,
        maxLines: multiline ? 8 : 1,
        onChanged: (v) => input = v,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(Msg.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, input.trim()),
          child: Text(Msg.okay),
        ),
      ],
    ),
  );
}

Future<bool> confirm(
  BuildContext c,
  String title,
  String text, {
  String? action,
  Widget? extra,
}) async =>
    await showDialog<bool>(
      context: c,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(title),
        content: extra == null
            ? Text(text)
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [Text(text), extra],
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(Msg.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action ?? Msg.okay),
          ),
        ],
      ),
    ) ==
    true;
