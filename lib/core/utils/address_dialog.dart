import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';

Future<String?> askAddress(BuildContext context, {String? title}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _AddressDialog(
      title: title ?? S.t('Where is the problem located?', 'أين موقع المشكلة؟'),
    ),
  );
}

class _AddressDialog extends StatefulWidget {
  const _AddressDialog({required this.title});
  final String title;

  @override
  State<_AddressDialog> createState() => _AddressDialogState();
}

class _AddressDialogState extends State<_AddressDialog> {
  final _ctrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final t = _ctrl.text.trim();
    if (t.length < 5) {
      setState(
        () => _error = S.t(
          'Please enter a complete, clear address',
          'يرجى كتابة عنوان واضح وكامل',
        ),
      );
      return;
    }
    Navigator.of(context).pop(t);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _ctrl,
        maxLines: 2,
        autofocus: true,
        decoration: InputDecoration(
          hintText: S.t(
            'Street, building number, floor, and area',
            'الشارع، رقم العمارة، الطابق، والمنطقة',
          ),
          errorText: _error,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(S.k('cancel')),
        ),
        TextButton(onPressed: _submit, child: Text(S.k('continue_text'))),
      ],
    );
  }
}

void disposeLater(List<ChangeNotifier> items) {
  Future.delayed(const Duration(milliseconds: 600), () {
    for (final i in items) {
      i.dispose();
    }
  });
}
