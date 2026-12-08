import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/auth_service.dart';
import 'validators.dart';

Future<void> showForgotPasswordDialog(BuildContext context) async {
  final ctrl = TextEditingController();
  String? error;
  bool sending = false;

  final sent = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(S.k('reset_password')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(S.k('reset_password_desc')),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                hintText: S.k('email'),
                errorText: error,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(S.k('cancel')),
          ),
          TextButton(
            onPressed: sending
                ? null
                : () async {
                    final e = Validators.email(ctrl.text);
                    if (e != null) {
                      setState(() => error = e);
                      return;
                    }
                    setState(() {
                      sending = true;
                      error = null;
                    });
                    try {
                      await AuthService().sendPasswordReset(ctrl.text);
                      if (ctx.mounted) Navigator.pop(ctx, true);
                    } on FirebaseAuthException catch (ex) {
                      setState(() {
                        sending = false;
                        error =
                            ex.message ??
                            S.t(
                              'Unable to send reset link.',
                              'تعذر إرسال رابط إعادة التعيين.',
                            );
                      });
                    } catch (_) {
                      setState(() {
                        sending = false;
                        error = S.t(
                          'Unable to send reset link.',
                          'تعذر إرسال رابط إعادة التعيين.',
                        );
                      });
                    }
                  },
            child: Text(sending ? S.k('sending') : S.k('send')),
          ),
        ],
      ),
    ),
  );
  ctrl.dispose();

  if (sent == true && context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(S.k('reset_link_sent'))));
  }
}
