import 'dart:math' as math;
import 'package:flutter/material.dart';

enum EyeLayout { auto, sideBySide, overUnder, mono }

/// A rectilinear single-eye camera for stereo videos such as the Kandao demo.
/// This deliberately does not label flat stereo footage as a spherical panorama.
class MonoVideoViewport extends StatefulWidget {
  const MonoVideoViewport({
    super.key,
    required this.child,
    required this.enabled,
    required this.sourceAspectRatio,
    required this.showControls,
    required this.onInteraction,
  });
  final Widget child;
  final bool enabled;
  final double sourceAspectRatio;
  final bool showControls;
  final VoidCallback onInteraction;

  @override
  State<MonoVideoViewport> createState() => _MonoVideoViewportState();
}

class _MonoVideoViewportState extends State<MonoVideoViewport> {
  EyeLayout _layout = EyeLayout.auto;
  static const _baseFov = 100.0;
  static const _minFov = 35.0;
  static const _defaultFov = 75.0;
  double _fov = _defaultFov;
  // Pan of the zoomed eye, in viewport pixels, from the centered position.
  Offset _pan = Offset.zero;
  // Last scale and focal point seen in the current gesture. Updates are
  // applied step by step: the point under the fingers stays under them, as
  // when zooming a photo, even when a finger joins or leaves mid-gesture
  // (the recognizer restarts the gesture then, and onScaleStart resets these).
  double _lastScale = 1;
  Offset _lastFocal = Offset.zero;

  static double _zoomFor(double fov) =>
      math.tan(_baseFov * math.pi / 360) / math.tan(fov * math.pi / 360);
  static double _fovFor(double zoom) =>
      math.atan(math.tan(_baseFov * math.pi / 360) / zoom) * 360 / math.pi;
  double get _zoom => _zoomFor(_fov);
  static final double _maxZoom = _zoomFor(_minFov);

  Offset _clampPan(Offset pan, Size eye, Size view, double zoom) {
    final maxX = math.max(0.0, (eye.width * zoom - view.width) / 2);
    final maxY = math.max(0.0, (eye.height * zoom - view.height) / 2);
    return Offset(pan.dx.clamp(-maxX, maxX), pan.dy.clamp(-maxY, maxY));
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final view = bounds.biggest;
      final center = view.center(Offset.zero);
      final sourceAspect = widget.sourceAspectRatio;
      final layout = _layout == EyeLayout.auto
          ? (sourceAspect >= 3 ? EyeLayout.sideBySide : EyeLayout.mono)
          : _layout;
      final columns = widget.enabled && layout == EyeLayout.sideBySide
          ? 2.0
          : 1.0;
      final rows = widget.enabled && layout == EyeLayout.overUnder ? 2.0 : 1.0;
      final eyeAspect = sourceAspect * rows / columns;
      // The player keeps one size while zooming: zoom and pan are a GPU
      // transform with the same scale on both axes, so the picture never
      // stretches. Resizing the native VLC surface per pinch frame made it
      // render at the old size (squeezed) until it caught up.
      // Normal mode: the player always fills the viewport and VLC letterboxes
      // the frame itself. Sizing it to the video's aspect made the native
      // surface resize once the size became known (seconds after opening),
      // and VLC showed a small, then squeezed, picture until it caught up.
      final eyeHeight = widget.enabled
          ? math.max(view.height, view.width / eyeAspect)
          : view.height;
      final eye = Size(
        widget.enabled ? eyeHeight * eyeAspect : view.width,
        eyeHeight,
      );
      final zoom = widget.enabled ? _zoom : 1.0;
      _pan = widget.enabled ? _clampPan(_pan, eye, view, zoom) : Offset.zero;
      final transform = Matrix4.identity()
        ..translateByDouble(_pan.dx, _pan.dy, 0, 1)
        ..scaleByDouble(zoom, zoom, 1, 1);
      return Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            key: const ValueKey('mono-drag-surface'),
            behavior: HitTestBehavior.opaque,
            onScaleStart: !widget.enabled
                ? null
                : (details) {
                    _lastScale = 1;
                    _lastFocal = details.localFocalPoint;
                    widget.onInteraction();
                  },
            onScaleUpdate: !widget.enabled
                ? null
                : (details) {
                    final step = details.scale / _lastScale;
                    final previousFocal = _lastFocal;
                    _lastScale = details.scale;
                    _lastFocal = details.localFocalPoint;
                    setState(() {
                      final before = _zoom;
                      final next = (before * step).clamp(1.0, _maxZoom);
                      _fov = _fovFor(next);
                      _pan = _clampPan(
                        details.localFocalPoint -
                            center -
                            (previousFocal - center - _pan) * (next / before),
                        eye,
                        view,
                        next,
                      );
                    });
                    widget.onInteraction();
                  },
            child: ClipRect(
              child: OverflowBox(
                minWidth: eye.width,
                maxWidth: eye.width,
                minHeight: eye.height,
                maxHeight: eye.height,
                child: Transform(
                  key: const ValueKey('mono-eye-transform'),
                  alignment: Alignment.center,
                  transform: transform,
                  child: ClipRect(
                    key: const ValueKey('mono-eye-crop'),
                    child: OverflowBox(
                      alignment: Alignment.topLeft,
                      minWidth: eye.width * columns,
                      maxWidth: eye.width * columns,
                      minHeight: eye.height * rows,
                      maxHeight: eye.height * rows,
                      child: widget.child,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (widget.enabled && widget.showControls)
            Positioned(
              left: 16,
              right: 16,
              top: MediaQuery.paddingOf(context).top + 64,
              child: Material(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        const SizedBox(width: 12),
                        const Text(
                          'Uma lente',
                          style: TextStyle(color: Colors.white),
                        ),
                        const Spacer(),
                        DropdownButton<EyeLayout>(
                          key: const ValueKey('mono-layout'),
                          value: _layout,
                          dropdownColor: Colors.black87,
                          style: const TextStyle(color: Colors.white),
                          items: const [
                            DropdownMenuItem(
                              value: EyeLayout.auto,
                              child: Text('Automático'),
                            ),
                            DropdownMenuItem(
                              value: EyeLayout.sideBySide,
                              child: Text('Lado a lado'),
                            ),
                            DropdownMenuItem(
                              value: EyeLayout.overUnder,
                              child: Text('Acima / abaixo'),
                            ),
                            DropdownMenuItem(
                              value: EyeLayout.mono,
                              child: Text('Imagem única'),
                            ),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() {
                              _layout = value;
                              _pan = Offset.zero;
                            });
                            widget.onInteraction();
                          },
                        ),
                        IconButton(
                          tooltip: 'Centralizar visão',
                          icon: const Icon(
                            Icons.center_focus_strong,
                            color: Colors.white,
                          ),
                          onPressed: () {
                            setState(() {
                              _pan = Offset.zero;
                              _fov = _defaultFov;
                            });
                            widget.onInteraction();
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}
