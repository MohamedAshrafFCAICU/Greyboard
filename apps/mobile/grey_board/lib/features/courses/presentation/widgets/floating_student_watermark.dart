import 'dart:async';
import 'dart:math';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Tamper-proof moving student watermark overlaid above the Jitsi WebView.
///
/// Uses [IgnorePointer] so meeting controls remain fully interactive while
/// displaying subtle semi-transparent forensic identity + live local timestamp.
class FloatingStudentWatermark extends StatefulWidget {
  final String watermarkText;

  const FloatingStudentWatermark({super.key, required this.watermarkText});

  @override
  State<FloatingStudentWatermark> createState() =>
      _FloatingStudentWatermarkState();
}

class _FloatingStudentWatermarkState extends State<FloatingStudentWatermark> {
  final Random _random = Random();
  Timer? _timer;
  late Alignment _alignment;
  late DateTime _clockLocal;

  @override
  void initState() {
    super.initState();
    _clockLocal = DateTime.now();
    _alignment = const Alignment(-0.55, -0.55);
    _timer = Timer.periodic(const Duration(seconds: 12), (_) => _reposition());
  }

  void _reposition() {
    if (!mounted) return;
    final dx = -0.78 + _random.nextDouble() * 1.56;
    final dy = -0.72 + _random.nextDouble() * 1.44;
    setState(() {
      _alignment = Alignment(dx, dy);
      _clockLocal = DateTime.now();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final localeTag = Localizations.localeOf(context).toLanguageTag();
    final timeStr = DateFormat.jms(localeTag).format(_clockLocal);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return IgnorePointer(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: AnimatedAlign(
          alignment: _alignment,
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 650),
          curve: Curves.easeOutCubic,
          child: Text(
            '${widget.watermarkText} • \u2066$timeStr\u2069',
            key: const Key('live_session_floating_watermark'),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.30),
              fontSize: 11,
              fontWeight: FontWeight.w500,
              fontFamily: 'monospace',
              fontFeatures: const [FontFeature.tabularFigures()],
              letterSpacing: 0.2,
              shadows: const [Shadow(color: Color(0x88000000), blurRadius: 3)],
            ),
          ),
        ),
      ),
    );
  }
}
