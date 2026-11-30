import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/utils/strings.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/dimens.dart';
import '../../../../core/theme/palette.dart';

/// A camera record key: machined ring, red lens that lights only while recording.
class RecordKey extends StatefulWidget {
  const RecordKey({
    super.key,
    required this.available,
    required this.recording,
    required this.label,
    required this.onPressed,
  });

  /// Styles the key as usable; taps always go through so the presenter can explain.
  final bool available, recording;
  final String label;
  final VoidCallback onPressed;

  @override
  State<RecordKey> createState() => _RecordKeyState();
}

class _RecordKeyState extends State<RecordKey> {
  bool _down = false, _focused = false;

  void _press() {
    if (widget.available) HapticFeedback.heavyImpact();
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    final on = widget.recording;
    final lens = on
        ? c.lensLit
        : widget.available
        ? c.lensIdle
        : c.lensOff;
    final text = on
        ? AppText.keyTimer.copyWith(color: Colors.white)
        : AppText.keyIdle.copyWith(color: widget.available ? c.lensIdleText : c.muted);
    return Semantics(
      button: true,
      label: on ? S.stopRecording : S.startRecording,
      child: FocusableActionDetector(
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => _press())},
        child: GestureDetector(
          onTapDown: (_) => setState(() => _down = true),
          onTapCancel: () => setState(() => _down = false),
          onTapUp: (_) => setState(() => _down = false),
          onTap: _press,
          child: AnimatedScale(
            scale: _down ? Motion.pressScale : 1,
            duration: Motion.press,
            curve: Motion.ease,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: Sizes.recordKey, maxHeight: Sizes.recordKey),
              child: AspectRatio(
                aspectRatio: 1,
                child: Container(
                  // Machined ring: a small tone shift inside one grey, lit from above.
                  padding: const EdgeInsets.all(Sizes.ring),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: c.ring),
                    border: Border.all(color: _focused ? c.primary : c.hairline, width: _focused ? Sizes.focusRing : 1),
                    boxShadow: [
                      BoxShadow(color: c.ringShadow, blurRadius: Space.xxl, offset: const Offset(0, Space.md)),
                    ],
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(Sizes.well),
                    decoration: BoxDecoration(shape: BoxShape.circle, color: c.well),
                    child: AnimatedContainer(
                      duration: Motion.lens,
                      curve: Motion.ease,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(center: const Alignment(-0.3, -0.4), radius: 0.9, colors: lens),
                      ),
                      child: Center(child: Text(widget.label, style: text)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
