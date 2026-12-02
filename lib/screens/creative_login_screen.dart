import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../config/customer_support_config.dart';
import '../services/mock_auth_service.dart';
import '../theme/portal_theme.dart';

/// Login — "The Pillars" concept.
///
/// The Hassan Allam icon is built from curved pillars. The navy header
/// repeats those pillars as an animated pattern (as in the brand book),
/// and the login card itself is cut in the same pillar shape, with
/// concave sides.
class CreativeLoginScreen extends StatefulWidget {
  const CreativeLoginScreen({super.key, required this.auth});
  final MockAuthService auth;
  @override
  State<CreativeLoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<CreativeLoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  String? _error;

  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..forward();

  @override
  void dispose() {
    _intro.dispose();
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

  void _openSupport({required String title, required String message}) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      builder: (_) => _SupportSheet(title: title, message: message),
    );
  }

  void _showForgotPassword() => _openSupport(
    title: 'Forgot your password?',
    message:
        'Contact Hassan Allam Properties Customer Care with your registered '
        'phone number and we will help you reset your password.',
  );

  void _showHelp() => _openSupport(
    title: 'Need help logging in?',
    message: 'Our Customer Care team is happy to help you access your account.',
  );

  InputDecoration _field(String label, IconData icon, {Widget? suffix}) {
    const idle = UnderlineInputBorder(
      borderSide: BorderSide(color: hapLine, width: 1.2),
    );
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(fontFamily: hapFont, color: hapInk),
      floatingLabelStyle: const TextStyle(
        fontFamily: hapFont,
        color: hapNavy,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
      ),
      prefixIcon: Icon(icon, size: 21),
      prefixIconColor: WidgetStateColor.resolveWith(
        (s) => s.contains(WidgetState.focused) ? hapNavy : hapWarmGrey,
      ),
      suffixIcon: suffix,
      suffixIconColor: hapInk,
      filled: false,
      contentPadding: const EdgeInsets.symmetric(vertical: 16),
      border: idle,
      enabledBorder: idle,
      focusedBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: hapNavy, width: 1.8),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final size = MediaQuery.sizeOf(context);
    final heroHeight = math.max(300.0, size.height * 0.44);

    final form = Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'RESIDENT LOGIN',
            style: TextStyle(
              fontFamily: hapFont,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 3,
              color: hapWarmGrey,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Log in to access your resident services.',
            style: TextStyle(
              fontFamily: hapFont,
              fontSize: 15,
              height: 1.45,
              color: hapNavy,
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            style: const TextStyle(
              fontFamily: hapNumberFont,
              fontSize: 16,
              letterSpacing: 1,
              color: hapNavy,
            ),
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
          const SizedBox(height: 6),
          TextFormField(
            controller: _password,
            obscureText: _obscure,
            enableSuggestions: false,
            autocorrect: false,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _login(),
            style: const TextStyle(
              fontFamily: hapFont,
              fontSize: 16,
              color: hapNavy,
            ),
            decoration: _field(
              'Password',
              Icons.lock_outline,
              suffix: IconButton(
                tooltip: _obscure ? 'Show password' : 'Hide password',
                onPressed: () => setState(() => _obscure = !_obscure),
                icon: Icon(
                  _obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 21,
                ),
              ),
            ),
            validator: (value) =>
                value == null || value.isEmpty ? 'Enter your password.' : null,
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
                  vertical: 14,
                ),
                textStyle: const TextStyle(
                  fontFamily: hapFont,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  decoration: TextDecoration.underline,
                  decorationColor: hapWarmGrey,
                ),
              ),
              child: const Text('Forgot password?'),
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () {
                _phone.text = MockAuthService.demoResident.phone;
                _password.text = MockAuthService.demoPassword;
                _formKey.currentState?.validate();
                setState(() => _error = null);
              },
              child: const Text('Use Demo Credentials'),
            ),
          ),
          _LoginButton(onPressed: _login),
        ],
      ),
    );

    return Theme(
      data: base.copyWith(
        textTheme: base.textTheme.apply(fontFamily: hapFont),
        colorScheme: base.colorScheme.copyWith(primary: hapNavy),
        textSelectionTheme: const TextSelectionThemeData(
          cursorColor: hapNavy,
          selectionHandleColor: hapNavy,
        ),
      ),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
        ),
        child: Scaffold(
          backgroundColor: hapCanvas,
          body: SingleChildScrollView(
            child: Column(
              children: [
                _Hero(height: heroHeight, intro: _intro),
                Transform.translate(
                  offset: const Offset(0, -70),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          children: [
                            _Reveal(
                              animation: _intro,
                              start: 0.35,
                              end: 1,
                              dy: 48,
                              child: PhysicalShape(
                                clipper: const _PillarClipper(depth: 14),
                                color: Colors.white,
                                elevation: 14,
                                shadowColor: hapNavy.withValues(alpha: .35),
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    34,
                                    30,
                                    34,
                                    30,
                                  ),
                                  child: form,
                                ),
                              ),
                            ),
                            const SizedBox(height: 26),
                            _Reveal(
                              animation: _intro,
                              start: 0.6,
                              end: 1,
                              child: _HelpRow(onTap: _showHelp),
                            ),
                            const SizedBox(height: 22),
                            Text(
                              '© ${DateTime.now().year} Hassan Allam Properties',
                              style: const TextStyle(
                                fontFamily: hapFont,
                                fontSize: 11.5,
                                letterSpacing: 0.4,
                                color: hapInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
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

/// Navy header: white logo, animated pillar pattern, big "Welcome".
class _Hero extends StatelessWidget {
  const _Hero({required this.height, required this.intro});
  final double height;
  final Animation<double> intro;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: DecoratedBox(
        decoration: const BoxDecoration(color: hapNavy),
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: intro,
                builder: (_, _) => CustomPaint(
                  painter: _PillarPatternPainter(progress: intro.value),
                ),
              ),
            ),
            // Keep the text side calm and readable.
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [hapNavy, hapNavy.withValues(alpha: 0)],
                    stops: const [0.2, 0.85],
                  ),
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 22, 28, 96),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Reveal(
                      animation: intro,
                      start: 0,
                      end: 0.4,
                      dy: -12,
                      child: const _WhiteLogo(height: 36),
                    ),
                    const Spacer(),
                    _Reveal(
                      animation: intro,
                      start: 0.12,
                      end: 0.55,
                      child: const Text(
                        'NORTH COAST  ·  RESIDENT PORTAL',
                        style: TextStyle(
                          fontFamily: hapFont,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 2.6,
                          color: hapWarmGrey,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _Reveal(
                      animation: intro,
                      start: 0.18,
                      end: 0.65,
                      child: Semantics(
                        header: true,
                        child: const Text(
                          'Welcome',
                          style: TextStyle(
                            fontFamily: hapHeadlineFont,
                            fontSize: 46,
                            height: 1,
                            letterSpacing: 2,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    AnimatedBuilder(
                      animation: intro,
                      builder: (_, _) {
                        final t = Curves.easeOutCubic.transform(
                          ((intro.value - 0.3) / 0.5).clamp(0.0, 1.0),
                        );
                        return Container(
                          width: 56 * t,
                          height: 2,
                          color: hapWarmGrey,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// White version of the official logo (approved colorway in the brand book)
/// for the navy header. Uses a pre-rendered transparent PNG.
class _WhiteLogo extends StatelessWidget {
  const _WhiteLogo({required this.height});
  final double height;
  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Hassan Allam Properties',
      image: true,
      excludeSemantics: true,
      child: Image.asset(
        'assets/images/hap_logo_white.png',
        height: height,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}

class _LoginButton extends StatelessWidget {
  const _LoginButton({required this.onPressed});
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: hapNavy,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        textStyle: const TextStyle(
          fontFamily: hapFont,
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
          letterSpacing: 2.4,
        ),
      ),
      child: const Row(
        children: [
          Text('LOG IN'),
          Spacer(),
          SizedBox(
            width: 28,
            height: 1.4,
            child: ColoredBox(color: hapWarmGrey),
          ),
          SizedBox(width: 6),
          Icon(Icons.arrow_forward, size: 19, color: hapWarmGrey),
        ],
      ),
    );
  }
}

class _HelpRow extends StatelessWidget {
  const _HelpRow({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text(
          'Having trouble logging in?',
          style: TextStyle(fontFamily: hapFont, fontSize: 13.5, color: hapInk),
        ),
        const SizedBox(height: 10),
        Material(
          color: Colors.white,
          shape: const StadiumBorder(side: BorderSide(color: hapLine)),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.support_agent_outlined, size: 19, color: hapNavy),
                  SizedBox(width: 10),
                  Text(
                    'Customer Care',
                    style: TextStyle(
                      fontFamily: hapFont,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: hapNavy,
                    ),
                  ),
                  SizedBox(width: 10),
                  SizedBox(
                    height: 14,
                    width: 1,
                    child: ColoredBox(color: hapLine),
                  ),
                  SizedBox(width: 10),
                  Text(
                    '19172',
                    style: TextStyle(
                      fontFamily: hapNumberFont,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1,
                      color: hapWarmGrey,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Fade + slide reveal driven by the intro controller.
class _Reveal extends StatelessWidget {
  const _Reveal({
    required this.animation,
    required this.start,
    required this.end,
    required this.child,
    this.dy = 22,
  });
  final Animation<double> animation;
  final double start;
  final double end;
  final double dy;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (_, child) {
        final t = Curves.easeOutCubic.transform(
          ((animation.value - start) / (end - start)).clamp(0.0, 1.0),
        );
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, dy * (1 - t)),
            child: child,
          ),
        );
      },
    );
  }
}

/// A pillar from the HAP icon: straight top and bottom, concave sides.
Path _pillarPath(Rect r, double depth) => Path()
  ..moveTo(r.left, r.top)
  ..quadraticBezierTo(r.left + depth, r.center.dy, r.left, r.bottom)
  ..lineTo(r.right, r.bottom)
  ..quadraticBezierTo(r.right - depth, r.center.dy, r.right, r.top)
  ..close();

class _PillarClipper extends CustomClipper<Path> {
  const _PillarClipper({required this.depth});
  final double depth;
  @override
  Path getClip(Size size) => _pillarPath(Offset.zero & size, depth);
  @override
  bool shouldReclip(_PillarClipper oldClipper) => oldClipper.depth != depth;
}

/// Brand-book pillar pattern: staggered columns of curved pillars that rise
/// into place, with a single Warm Grey accent pillar.
class _PillarPatternPainter extends CustomPainter {
  _PillarPatternPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const w = 24.0, gap = 16.0, h = 104.0, vGap = 12.0;
    final paint = Paint()..isAntiAlias = true;
    var col = 0;
    for (var x = size.width - w - 14; x > -w; x -= w + gap, col++) {
      final t = Curves.easeOutCubic.transform(
        ((progress * 1.7) - col * 0.09).clamp(0.0, 1.0),
      );
      if (t == 0) continue;
      final shift = col.isOdd ? h / 2 + vGap / 2 : 0.0;
      var row = 0;
      for (var y = -h + shift; y < size.height; y += h + vGap, row++) {
        final rect = Rect.fromLTWH(x, y + (1 - t) * 36, w, h);
        final accent = col == 1 && row == 2;
        paint.color = accent
            ? hapWarmGrey.withValues(alpha: .75 * t)
            : Colors.white.withValues(alpha: .075 * t);
        canvas.drawPath(_pillarPath(rect, 6), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_PillarPatternPainter old) => old.progress != progress;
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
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
                  borderRadius: BorderRadius.circular(4),
                ),
                textStyle: const TextStyle(
                  fontFamily: hapFont,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                ),
              ),
              child: const Text('GOT IT'),
            ),
          ],
        ),
      ),
    );
  }
}
