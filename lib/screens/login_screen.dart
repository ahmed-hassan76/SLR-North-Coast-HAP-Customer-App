import 'package:material_ui/material_ui.dart';

import '../config/customer_support_config.dart';
import '../services/mock_auth_service.dart';
import '../theme/portal_theme.dart';
import '../widgets/portal_layout.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.auth});
  final MockAuthService auth;
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  void _login() {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    if (!widget.auth.login(_phone.text, _password.text)) {
      setState(() => _error = 'Incorrect phone number or password.');
    }
  }

  void _showForgotPassword() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      builder: (_) => const _SupportSheet(
        title: 'Forgot your password?',
        message:
            'Contact Hassan Allam Properties Customer Care with your registered '
            'phone number and we will help you reset your password.',
      ),
    );
  }

  void _showHelp() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      builder: (_) => const _SupportSheet(
        title: 'Need help logging in?',
        message:
            'Our Customer Care team is happy to help you access your account.',
      ),
    );
  }

  InputDecoration _field(String label, IconData icon, {Widget? suffix}) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: hapLine),
    );
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(fontFamily: hapFont, color: hapInk),
      floatingLabelStyle: const TextStyle(
        fontFamily: hapFont,
        color: hapNavy,
        fontWeight: FontWeight.w600,
      ),
      prefixIcon: Icon(icon),
      prefixIconColor: hapInk,
      suffixIcon: suffix,
      suffixIconColor: hapInk,
      filled: true,
      fillColor: Colors.white,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: hapNavy, width: 1.6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    return Theme(
      data: base.copyWith(
        textTheme: base.textTheme.apply(fontFamily: hapFont),
        scaffoldBackgroundColor: hapCanvas,
        colorScheme: base.colorScheme.copyWith(primary: hapNavy),
        textSelectionTheme: const TextSelectionThemeData(
          cursorColor: hapNavy,
          selectionHandleColor: hapNavy,
        ),
      ),
      child: PortalScaffold(
        maxWidth: 460,
        centerVertically: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Panel(
              padding: const EdgeInsets.fromLTRB(24, 30, 24, 26),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: SizedBox(
                        width: 36,
                        height: 3,
                        child: ColoredBox(color: hapWarmGrey),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Semantics(
                      header: true,
                      child: const Text(
                        'Welcome',
                        style: TextStyle(
                          fontFamily: hapHeadlineFont,
                          fontSize: 34,
                          fontWeight: FontWeight.w400,
                          letterSpacing: 1.5,
                          color: hapNavy,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Log in to access your resident services.',
                      style: TextStyle(
                        fontFamily: hapFont,
                        fontSize: 14.5,
                        height: 1.5,
                        color: hapInk,
                      ),
                    ),
                    const SizedBox(height: 28),
                    TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      style: const TextStyle(fontFamily: hapNumberFont),
                      decoration: _field('Phone Number', Icons.phone_outlined),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Enter your phone number.';
                        }
                        if (!RegExp(r'^\d{11}$').hasMatch(value.trim())) {
                          return 'Enter an 11-digit phone number.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 18),
                    TextFormField(
                      controller: _password,
                      obscureText: _obscure,
                      enableSuggestions: false,
                      autocorrect: false,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _login(),
                      style: const TextStyle(fontFamily: hapFont),
                      decoration: _field(
                        'Password',
                        Icons.lock_outline,
                        suffix: IconButton(
                          tooltip:
                              _obscure ? 'Show password' : 'Hide password',
                          onPressed: () =>
                              setState(() => _obscure = !_obscure),
                          icon: Icon(
                            _obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      validator: (value) => value == null || value.isEmpty
                          ? 'Enter your password.'
                          : null,
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            _error!,
                            style: TextStyle(
                              fontFamily: hapFont,
                              color: base.colorScheme.error,
                            ),
                          ),
                        ),
                      ),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(
                        onPressed: _showForgotPassword,
                        style: TextButton.styleFrom(
                          foregroundColor: hapNavy,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 12,
                          ),
                          textStyle: const TextStyle(
                            fontFamily: hapFont,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        child: const Text('Forgot password?'),
                      ),
                    ),
                    const SizedBox(height: 6),
                    FilledButton(
                      onPressed: _login,
                      style: FilledButton.styleFrom(
                        backgroundColor: hapNavy,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        textStyle: const TextStyle(
                          fontFamily: hapFont,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.2,
                        ),
                      ),
                      child: const Text('LOG IN'),
                    ),
                    const SizedBox(height: 22),
                    const Divider(color: hapLine, height: 1),
                    const SizedBox(height: 16),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'Having trouble logging in?',
                          style: TextStyle(
                            fontFamily: hapFont,
                            fontSize: 13.5,
                            color: hapInk,
                          ),
                        ),
                        TextButton(
                          onPressed: _showHelp,
                          style: TextButton.styleFrom(
                            foregroundColor: hapNavy,
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            textStyle: const TextStyle(
                              fontFamily: hapFont,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          child: const Text('Contact Customer Care'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              '© ${DateTime.now().year} Hassan Allam Properties',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: hapFont,
                fontSize: 12,
                color: hapInk,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SupportSheet extends StatelessWidget {
  const _SupportSheet({required this.title, required this.message});
  final String title;
  final String message;

  IconData _icon(SupportContact c) => switch (c) {
        SupportContact.hotline => Icons.call_outlined,
        SupportContact.email => Icons.mail_outline,
        SupportContact.whatsApp => Icons.chat_outlined,
      };

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontFamily: hapHeadlineFont,
                fontSize: 22,
                fontWeight: FontWeight.w400,
                color: hapNavy,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: const TextStyle(
                fontFamily: hapFont,
                fontSize: 14,
                height: 1.5,
                color: hapInk,
              ),
            ),
            const SizedBox(height: 18),
            for (final c in SupportContact.values)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: hapWarmTint,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(_icon(c), color: hapNavy, size: 20),
                    const SizedBox(width: 12),
                    Text(
                      c.label,
                      style: const TextStyle(
                        fontFamily: hapFont,
                        fontSize: 13,
                        color: hapInk,
                      ),
                    ),
                    const Spacer(),
                    SelectableText(
                      c.value,
                      style: const TextStyle(
                        fontFamily: hapNumberFont,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: hapNavy,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              style: FilledButton.styleFrom(
                backgroundColor: hapNavy,
                minimumSize: const Size(0, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                textStyle: const TextStyle(
                  fontFamily: hapFont,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: const Text('Got it'),
            ),
          ],
        ),
      ),
    );
  }
}
