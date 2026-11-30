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
    required this.enabled,
    required this.recording,
    required this.label,
    required this.onPressed,
  });
  final bool enabled, recording;
  final String label;
  final VoidCallback onPressed;

  @override
  State<RecordKey> createState() => _RecordKeyState();
}

class _RecordKeyState extends State<RecordKey> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    final on = widget.recording;
    final lens = on
        ? c.lensLit
        : widget.enabled
        ? c.lensIdle
        : c.lensOff;
    final text = on
        ? AppText.keyTimer.copyWith(color: Colors.white)
        : AppText.keyIdle.copyWith(color: widget.enabled ? c.lensIdleText : c.muted);
    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: on ? S.stopRecording : S.startRecording,
      child: GestureDetector(
        onTapDown: widget.enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: widget.enabled ? (_) => setState(() => _down = false) : null,
        onTap: widget.enabled
            ? () {
                HapticFeedback.heavyImpact();
                widget.onPressed();
              }
            : null,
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
                  border: Border.all(color: c.hairline),
                  boxShadow: [BoxShadow(color: c.ringShadow, blurRadius: Space.xxl, offset: const Offset(0, Space.md))],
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
    );
  }
}
