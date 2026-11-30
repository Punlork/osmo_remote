import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../theme/dimens.dart';

/// The one press style for every button: shrink slightly and tick the vibrator.
/// Material ripples are turned off in the theme so nothing else competes with it.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child, this.haptic = HapticFeedback.lightImpact});
  final Widget child;
  final Future<void> Function() haptic;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _set(bool down) {
    if (down == _down) return;
    if (down) widget.haptic();
    setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (_) => _set(true),
    onPointerUp: (_) => _set(false),
    onPointerCancel: (_) => _set(false),
    child: AnimatedScale(
      scale: _down ? Motion.pressScale : 1,
      duration: Motion.press,
      curve: Motion.ease,
      child: widget.child,
    ),
  );
}
