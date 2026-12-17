import 'package:material_ui/material_ui.dart';

/// Subtle pulsing live indicator dot respecting `MediaQuery.disableAnimationsOf`.
class LiveSessionPulseDot extends StatefulWidget {
  final Color? color;
  final double size;

  const LiveSessionPulseDot({super.key, this.color, this.size = 8.0});

  @override
  State<LiveSessionPulseDot> createState() => _LiveSessionPulseDotState();
}

class _LiveSessionPulseDotState extends State<LiveSessionPulseDot>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _controller?.dispose();
      _controller = null;
    } else {
      _controller ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1100),
      )..repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveColor = widget.color ?? Theme.of(context).colorScheme.error;
    final controller = _controller;
    if (controller == null) {
      return _DotBox(color: effectiveColor, size: widget.size, opacity: 1.0);
    }
    return AnimatedBuilder(
      animation: controller,
      builder: (_, _) => _DotBox(
        color: effectiveColor,
        size: widget.size,
        opacity: 0.45 + (controller.value * 0.55),
      ),
    );
  }
}

class _DotBox extends StatelessWidget {
  final Color color;
  final double size;
  final double opacity;

  const _DotBox({
    required this.color,
    required this.size,
    required this.opacity,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: opacity,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}
