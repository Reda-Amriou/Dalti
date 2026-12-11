import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';

import '../../cubits/auth_cubit.dart';
import '../../l10n/l10n.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// SMS code verification (6 digits). MVP: the code is always 123456.
class OtpScreen extends StatefulWidget {
  final String name;
  final String phone;
  const OtpScreen({super.key, required this.name, required this.phone});

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  static const demoCode = '123456';
  final _code = TextEditingController();
  final _focus = FocusNode();
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _verify() {
    final l = context.l10n;
    if (_code.text != demoCode) {
      setState(() => _error = l.wrongCode);
      return;
    }
    // Back to the root route, then switch state: the root becomes the role screen.
    Navigator.of(context).popUntil((r) => r.isFirst);
    context.read<AuthCubit>().login(widget.name, widget.phone);
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final l = context.l10n;
    final text = _code.text;
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: BackSquareButton()),
              const SizedBox(height: 30),
              const IconBox(Icons.sms_outlined, size: 70),
              const SizedBox(height: 20),
              Eyebrow(l.otpEyebrow),
              const SizedBox(height: 8),
              Text(l.otpTitle,
                  style: const TextStyle(
                      fontSize: 25, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(l.otpSub,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted, fontSize: 13)),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(widget.phone,
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 26),
              // 6 boxes drawn over an invisible text field.
              Directionality(
                textDirection: TextDirection.ltr,
                child: GestureDetector(
                  onTap: () => _focus.requestFocus(),
                  child: Stack(
                    children: [
                      Row(
                        children: List.generate(6, (i) {
                          final filled = i < text.length;
                          final active = i == text.length && _focus.hasFocus;
                          return Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 3.5),
                              child: AspectRatio(
                                aspectRatio: 1,
                                child: Container(
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: _error != null
                                          ? AppColors.danger
                                          : (active
                                              ? AppColors.accent
                                              : AppColors.line),
                                      width: active ? 1.6 : 1,
                                    ),
                                  ),
                                  child: Text(filled ? text[i] : '',
                                      style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w700)),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                      Positioned.fill(
                        child: Opacity(
                          opacity: 0,
                          child: TextField(
                            controller: _code,
                            focusNode: _focus,
                            autofocus: true,
                            keyboardType: TextInputType.number,
                            showCursor: false,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(6),
                            ],
                            onChanged: (v) {
                              setState(() => _error = null);
                              if (v.length == 6) _verify();
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!,
                    style:
                        TextStyle(color: AppColors.danger, fontSize: 12)),
              ],
              const SizedBox(height: 18),
              InfoNote(l.demoCode,
                  icon: Icons.info_outline_rounded, tone: Tone.warning),
              const SizedBox(height: 22),
              PrimaryButton(label: l.verify, onPressed: _verify),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () {},
                child: Text(l.resendCode),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
