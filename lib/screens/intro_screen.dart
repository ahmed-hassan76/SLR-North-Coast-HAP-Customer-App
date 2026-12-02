import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

/// Plays the intro once per app launch, then reveals [child].
class IntroGate extends StatefulWidget {
  const IntroGate({super.key, required this.child});
  final Widget child;

  static bool _played = false;

  @override
  State<IntroGate> createState() => _IntroGateState();
}

class _IntroGateState extends State<IntroGate> {
  late bool _showIntro = !IntroGate._played;

  void _finish() {
    IntroGate._played = true;
    if (mounted) setState(() => _showIntro = false);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 1300),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInOut,
      // Login fades in and settles into place while the video fades away.
      transitionBuilder: (child, animation) {
        final isIntro = child.key == const ValueKey('intro');
        if (isIntro) {
          return FadeTransition(opacity: animation, child: child);
        }
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.03),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      layoutBuilder: (current, previous) =>
          Stack(fit: StackFit.expand, children: [...previous, ?current]),
      child: _showIntro
          ? IntroScreen(key: const ValueKey('intro'), onFinished: _finish)
          : KeyedSubtree(key: const ValueKey('app'), child: widget.child),
    );
  }
}

/// Full-screen intro video: a wave rushes in diagonally over the sand,
/// pulls back, and leaves "SWAN LAKE NORTH COAST" and the Hassan Allam
/// Properties logo carved in the sand. The app opens when it ends.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key, required this.onFinished});
  final VoidCallback onFinished;

  static const videoAsset = 'assets/videos/intro_waves.mp4';

  /// Start opening the app this long before the video ends, so the
  /// video never stops on a frozen frame.
  static const handOffBeforeEnd = Duration(milliseconds: 900);

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  final _video = VideoPlayerController.asset(IntroScreen.videoAsset);
  bool _ready = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _video.addListener(_onVideoTick);
    _video
        .initialize()
        .then((_) {
          if (!mounted) return;
          _video
            ..setVolume(0)
            ..play();
          setState(() => _ready = true);
        })
        .catchError((Object _) {
          // No video found or it can't play: go straight to the app.
          _finish();
        });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _finish());
    }
  }

  void _onVideoTick() {
    final value = _video.value;
    if (value.hasError) {
      _finish();
    } else if (value.isInitialized &&
        value.duration > Duration.zero &&
        value.position >= value.duration - IntroScreen.handOffBeforeEnd) {
      _finish();
    }
  }

  void _finish() {
    if (_done) return;
    _done = true;
    widget.onFinished();
  }

  @override
  void dispose() {
    _video
      ..removeListener(_onVideoTick)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Same sand colour as the Android launch screen and the first frame.
      backgroundColor: const Color(0xFFC6C0A4),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _finish,
        child: _ready
            ? SizedBox.expand(
                child: FittedBox(
                  fit: BoxFit.cover,
                  clipBehavior: Clip.hardEdge,
                  child: SizedBox(
                    width: _video.value.size.width,
                    height: _video.value.size.height,
                    child: VideoPlayer(_video),
                  ),
                ),
              )
            : const SizedBox.expand(),
      ),
    );
  }
}
