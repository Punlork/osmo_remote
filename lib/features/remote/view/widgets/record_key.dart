import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/utils/strings.dart';
import '../../../../core/widgets/press_scale.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/dimens.dart';
import '../../../../core/theme/palette.dart';

/// The record key: a flat lens, solid red only while recording.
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
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    final on = widget.recording;
    final lens = on
        ? c.lensRec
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
        actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onPressed())},
        child: GestureDetector(
          onTap: widget.onPressed,
          // Recording is the big action: stronger buzz than the other buttons.
          child: PressScale(
            haptic: widget.available ? HapticFeedback.heavyImpact : HapticFeedback.lightImpact,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: Sizes.recordKey, maxHeight: Sizes.recordKey),
              child: AspectRatio(
                aspectRatio: 1,
                child: AnimatedContainer(
                  duration: Motion.lens,
                  curve: Motion.ease,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: lens,
                    // Hairline keeps the dark idle lens visible on the page; focus turns it into a ring.
                    border: Border.all(
                      color: _focused ? c.primary : (on ? lens : c.hairline),
                      width: _focused ? Sizes.focusRing : 1,
                    ),
                    boxShadow: [
                      if (on) BoxShadow(color: c.lensGlow, blurRadius: Space.xxl, offset: const Offset(0, Space.md)),
                    ],
                  ),
                  // Short screens (tablet landscape) shrink the key; the timer shrinks with it instead of wrapping.
                  child: Padding(
                    padding: const EdgeInsets.all(Space.lg),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(widget.label, style: text),
                      ),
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
