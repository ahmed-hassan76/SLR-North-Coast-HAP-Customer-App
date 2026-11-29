import 'package:material_ui/material_ui.dart';

import '../theme/portal_theme.dart';

/// Shared Hassan Allam–styled building blocks for the More-tab screens.

/// A branded sub-page: back arrow, Aboreto title, scrolling body and an
/// optional sticky bottom button.
class HapPage extends StatelessWidget {
  const HapPage({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.bottom,
    this.actions,
  });
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final Widget? bottom;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: hapCanvas,
      appBar: AppBar(
        backgroundColor: hapCanvas,
        surfaceTintColor: Colors.transparent,
        foregroundColor: hapNavy,
        elevation: 0,
        titleSpacing: 4,
        actions: actions,
        title: Text(
          title,
          style: const TextStyle(
            fontFamily: hapHeadlineFont,
            fontSize: 21,
            letterSpacing: 1,
            color: hapNavy,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 32),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (subtitle != null) ...[
                  Text(subtitle!, style: hapBody),
                  const SizedBox(height: 20),
                ],
                ...children,
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: bottom == null
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: hapLine)),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: bottom,
                  ),
                ),
              ),
            ),
    );
  }
}

const hapBody = TextStyle(
  fontFamily: hapFont,
  fontSize: 14.5,
  height: 1.5,
  color: hapInk,
);

const hapLabel = TextStyle(
  fontFamily: hapFont,
  fontSize: 14.5,
  fontWeight: FontWeight.w600,
  color: hapNavy,
);

/// Rounded white card with a soft shadow.
class HapCard extends StatelessWidget {
  const HapCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color = Colors.white,
    this.onTap,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: hapNavy.withValues(alpha: .07),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Small uppercase section title with a sand-coloured dash.
class HapSectionTitle extends StatelessWidget {
  const HapSectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Row(
        children: [
          Container(width: 18, height: 2, color: hapWarmGrey),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text.toUpperCase(),
              style: const TextStyle(
                fontFamily: hapFont,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 2.4,
                color: hapNavy,
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Rounded input decoration used across forms.
InputDecoration hapField(String label, {IconData? icon, String? hint}) {
  final idle = OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(color: hapLine, width: 1.2),
  );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    labelStyle: const TextStyle(fontFamily: hapFont, color: hapInk),
    floatingLabelStyle: const TextStyle(
      fontFamily: hapFont,
      color: hapNavy,
      fontWeight: FontWeight.w600,
    ),
    hintStyle: TextStyle(
      fontFamily: hapFont,
      color: hapInk.withValues(alpha: .6),
    ),
    prefixIcon: icon == null ? null : Icon(icon, size: 21),
    prefixIconColor: hapWarmGrey,
    filled: true,
    fillColor: Colors.white,
    border: idle,
    enabledBorder: idle,
    focusedBorder: idle.copyWith(
      borderSide: const BorderSide(color: hapNavy, width: 1.8),
    ),
    alignLabelWithHint: true,
  );
}

/// Navy primary button.
class HapButton extends StatelessWidget {
  const HapButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = Icons.arrow_forward,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: hapNavy,
        foregroundColor: Colors.white,
        disabledBackgroundColor: hapLine,
        minimumSize: const Size(0, 54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontFamily: hapFont,
          fontSize: 15,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label),
          if (icon != null) ...[
            const SizedBox(width: 8),
            Icon(icon, size: 19),
          ],
        ],
      ),
    );
  }
}

/// Pill choice used for options (contact method, timing, category…).
class HapChoice extends StatelessWidget {
  const HapChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.enabled = true,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final fg = !enabled
        ? hapInk.withValues(alpha: .4)
        : selected
            ? Colors.white
            : hapNavy;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? hapNavy : Colors.white,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? hapNavy : hapLine),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 17, color: fg),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: hapFont,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: fg,
                    decoration: enabled ? null : TextDecoration.lineThrough,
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

/// Small coloured status badge.
class HapBadge extends StatelessWidget {
  const HapBadge(this.text, {super.key, this.color = hapWarmGrey});
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: hapFont,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: Color.lerp(color, Colors.black, .3),
        ),
      ),
    );
  }
}

/// Rounded icon tile.
class HapIconTile extends StatelessWidget {
  const HapIconTile(this.icon, {super.key, this.color = hapNavy, this.size = 44});
  final IconData icon;
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color == hapNavy ? hapWarmTint : color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(size * .32),
      ),
      child: Icon(icon, color: color, size: size * .5),
    );
  }
}

/// Read-only info row (e.g. the resident's unit on a form).
class HapInfoRow extends StatelessWidget {
  const HapInfoRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: hapWarmTint,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: hapWarmGrey, size: 21),
          const SizedBox(width: 12),
          Text(label, style: hapBody.copyWith(fontSize: 13.5)),
          const Spacer(),
          Text(value, style: hapLabel),
        ],
      ),
    );
  }
}

/// Success sheet shown after a request is submitted. Closes the page too.
Future<void> showHapSuccess(
  BuildContext context, {
  required String title,
  required String message,
  String? reference,
  bool closePage = true,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: Colors.white,
    isScrollControlled: true,
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: hapWarmTint,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_rounded,
                color: hapNavy,
                size: 38,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: hapHeadlineFont,
                fontSize: 22,
                color: hapNavy,
              ),
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center, style: hapBody),
            if (reference != null) ...[
              const SizedBox(height: 16),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: hapWarmTint,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Reference  ',
                        style: hapBody.copyWith(fontSize: 13),
                      ),
                      TextSpan(
                        text: reference,
                        style: const TextStyle(
                          fontFamily: hapNumberFont,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: hapNavy,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: HapButton(
                label: 'Done',
                icon: null,
                onPressed: () => Navigator.pop(sheet),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  if (closePage && context.mounted) Navigator.maybePop(context);
}
