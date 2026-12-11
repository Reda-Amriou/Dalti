import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/l10n.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import 'otp_screen.dart';

/// Sign up / sign in with an Algerian mobile number (+213) and an SMS code.
/// No email and no password: the most common pattern for Algerian users.
class LoginScreen extends StatefulWidget {
  final bool register;
  const LoginScreen({super.key, this.register = true});

  /// Algerian mobile: 05/06/07 + 8 digits, with or without the leading 0.
  static bool isValidAlgerianMobile(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    return RegExp(r'^0?[567]\d{8}$').hasMatch(digits);
  }

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  bool _accepted = true;
  late bool _register = widget.register;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final digits = _phone.text.replaceAll(RegExp(r'\D'), '');
    final local = digits.startsWith('0') ? digits.substring(1) : digits;
    final pretty =
        '+213 ${local.substring(0, 3)} ${local.substring(3, 5)} ${local.substring(5, 7)} ${local.substring(7)}';
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => OtpScreen(name: _register ? _name.text : '', phone: pretty),
    ));
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Text(text,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
      );

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final l = context.l10n;
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BackSquareButton(),
                const SizedBox(height: 25),
                Eyebrow(_register ? l.registerEyebrow : l.loginEyebrow),
                const SizedBox(height: 6),
                Text(_register ? l.createAccount : l.loginTitle,
                    style: const TextStyle(
                        fontSize: 25,
                        letterSpacing: -0.8,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Text(l.loginSub,
                    style: TextStyle(
                        color: AppColors.muted, fontSize: 13, height: 1.5)),
                const SizedBox(height: 26),
                if (_register) ...[
                  _label(l.fullName),
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    decoration: inputDeco('Amine Meziane'),
                    validator: (v) => (v == null || v.trim().length < 3)
                        ? l.invalidName
                        : null,
                  ),
                  const SizedBox(height: 16),
                ],
                _label(l.phone),
                Directionality(
                  // Phone numbers stay left-to-right even in Arabic.
                  textDirection: TextDirection.ltr,
                  child: TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9 ]')),
                      LengthLimitingTextInputFormatter(14),
                    ],
                    decoration: inputDeco('555 12 34 56',
                        prefixText: '🇩🇿 +213  '),
                    validator: (v) => LoginScreen.isValidAlgerianMobile(v ?? '')
                        ? null
                        : l.invalidPhone,
                  ),
                ),
                if (_register) ...[
                  const SizedBox(height: 14),
                  InkWell(
                    onTap: () => setState(() => _accepted = !_accepted),
                    child: Row(
                      children: [
                        Checkbox(
                          value: _accepted,
                          onChanged: (v) =>
                              setState(() => _accepted = v ?? false),
                        ),
                        Expanded(
                          child: Text(l.acceptTerms,
                              style: TextStyle(
                                  fontSize: 12, color: AppColors.muted)),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                PrimaryButton(
                  label: l.sendCode,
                  icon: Icons.sms_outlined,
                  onPressed: (_register && !_accepted) ? null : _submit,
                ),
                const SizedBox(height: 18),
                Center(
                  child: TextButton(
                    onPressed: () => setState(() => _register = !_register),
                    child: Text(_register
                        ? l.haveAccount
                        : l.noAccount),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
