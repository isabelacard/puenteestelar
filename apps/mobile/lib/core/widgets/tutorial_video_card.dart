import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../orientation_lock.dart';
import '../theme/app_colors.dart';

/// Shared tutorial video card used in Onboarding Tutorial, Tuto Enseñanza, and Tuto Repaso.
/// Attempts to play [videoAssetPath] via `video_player` and gracefully falls back to the
/// Figma thumbnail + fullscreen preview if the local `.mp4` has not been placed yet.
class TutorialVideoCard extends StatefulWidget {
  const TutorialVideoCard({
    super.key,
    required this.videoAssetPath,
    this.thumbnailAsset = 'assets/images/tutorial_thumb.png',
  });

  final String videoAssetPath;
  final String thumbnailAsset;

  @override
  State<TutorialVideoCard> createState() => _TutorialVideoCardState();
}

class _TutorialVideoCardState extends State<TutorialVideoCard> {
  VideoPlayerController? _controller;
  bool _isInitialized = false;
  bool _isPlaying = false;
  bool _isLoading = false;

  @override
  void didUpdateWidget(covariant TutorialVideoCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoAssetPath != widget.videoAssetPath) {
      _disposeController();
    }
  }

  void _disposeController() {
    _controller?.dispose();
    _controller = null;
    _isInitialized = false;
    _isPlaying = false;
    _isLoading = false;
  }

  @override
  void dispose() {
    _disposeController();
    super.dispose();
  }

  Future<void> _togglePlay() async {
    if (_isLoading) return;

    if (_isInitialized && _controller != null) {
      if (_controller!.value.isPlaying) {
        await _controller!.pause();
        if (mounted) setState(() => _isPlaying = false);
      } else {
        await _controller!.play();
        if (mounted) setState(() => _isPlaying = true);
      }
      return;
    }

    setState(() => _isLoading = true);
    try {
      final controller = VideoPlayerController.asset(widget.videoAssetPath);
      await controller.initialize();
      await controller.setLooping(true);
      await controller.play();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _isInitialized = true;
        _isPlaying = true;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('El video no está disponible.')),
      );
    }
  }

  Future<bool> _ensureController() async {
    if (_isInitialized && _controller != null) return true;
    setState(() => _isLoading = true);
    try {
      final controller = VideoPlayerController.asset(widget.videoAssetPath);
      await controller.initialize();
      await controller.setLooping(true);
      if (!mounted) {
        await controller.dispose();
        return false;
      }
      setState(() {
        _controller = controller;
        _isInitialized = true;
        _isLoading = false;
      });
      return true;
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
      return false;
    }
  }

  Future<void> _openFullscreenModal() async {
    if (_isLoading) return;
    final ok = await _ensureController();
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('El video no está disponible.')),
      );
      return;
    }
    final controller = _controller!;
    await controller.play();
    if (!mounted) return;
    setState(() => _isPlaying = true);
    final snapshot = _PlaybackSnapshot(
      position: controller.value.position,
      playing: true,
    );
    await Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder<void>(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 200),
        pageBuilder: (_, _, _) =>
            _FullscreenVideoPage(controller: controller, snapshot: snapshot),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
    if (!mounted || _controller != controller) return;
    if (snapshot.reset) {
      // "Cerrar": back to the start, paused.
      await controller.pause();
      await controller.seekTo(Duration.zero);
      if (mounted) setState(() => _isPlaying = false);
      return;
    }
    // "Minimizar" / back gesture: keep playing from where fullscreen left off.
    await controller.seekTo(snapshot.position);
    await controller.play();
    if (mounted) setState(() => _isPlaying = true);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surfaceNight.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.lavenderBorder, width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (_isInitialized && _controller != null)
                    FittedBox(
                      fit: BoxFit.cover,
                      child: SizedBox(
                        width: _controller!.value.size.width,
                        height: _controller!.value.size.height,
                        child: VideoPlayer(_controller!),
                      ),
                    )
                  else
                    Image.asset(widget.thumbnailAsset, fit: BoxFit.cover),
                  // Play / Pause center button
                  Center(
                    child: GestureDetector(
                      onTap: _togglePlay,
                      child: AnimatedOpacity(
                        opacity: _isPlaying ? 0.35 : 1.0,
                        duration: const Duration(milliseconds: 200),
                        child: Container(
                          width: 78,
                          height: 78,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.cosmicBg.withValues(alpha: 0.45),
                            border: Border.all(
                              color: AppColors.brandPink,
                              width: 3,
                            ),
                          ),
                          child: _isLoading
                              ? const Padding(
                                  padding: EdgeInsets.all(22),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 3,
                                    color: AppColors.brandCyan,
                                  ),
                                )
                              : Icon(
                                  _isPlaying
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  color: AppColors.brandCyan,
                                  size: 46,
                                ),
                        ),
                      ),
                    ),
                  ),
                  // Fullscreen button top-right
                  Positioned(
                    top: 12,
                    right: 12,
                    child: GestureDetector(
                      onTap: _openFullscreenModal,
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: AppColors.brandCyan,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: const [
                            BoxShadow(
                              color: AppColors.brandCyanShadow,
                              offset: Offset(0, 2),
                              blurRadius: 0,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.open_in_full_rounded,
                          color: AppColors.surfaceWhite,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          ShipTimelineScrubber(controller: _isInitialized ? _controller : null),
        ],
      ),
    );
  }
}

/// Timeline scrubber. Drag or tap anywhere on the track to seek. The thumb
/// is the spaceship asset by default, or a small circle when [useShip] is
/// false (fullscreen). Renders an idle track when [controller] is null.
class ShipTimelineScrubber extends StatefulWidget {
  const ShipTimelineScrubber({
    super.key,
    required this.controller,
    this.trackColor = AppColors.lavenderBorder,
    this.useShip = true,
    this.onDragStateChanged,
  });

  final VideoPlayerController? controller;
  final Color trackColor;
  final bool useShip;

  /// Called with true when the user starts scrubbing and false when done.
  final ValueChanged<bool>? onDragStateChanged;

  @override
  State<ShipTimelineScrubber> createState() => _ShipTimelineScrubberState();
}

class _ShipTimelineScrubberState extends State<ShipTimelineScrubber> {
  double? _dragFraction;
  bool _wasPlaying = false;

  double get _thumbWidth => widget.useShip ? 48 : 14;
  double get _thumbHeight => widget.useShip ? 28 : 14;
  double get _trackHeight => widget.useShip ? 6 : 4;

  double _fractionFor(double dx, double width) {
    final usable = width - _thumbWidth;
    if (usable <= 0) return 0;
    return ((dx - _thumbWidth / 2) / usable).clamp(0.0, 1.0);
  }

  void _seek(double fraction) {
    final c = widget.controller;
    if (c == null) return;
    final total = c.value.duration.inMilliseconds;
    if (total <= 0) return;
    c.seekTo(Duration(milliseconds: (total * fraction).round()));
  }

  void _startDrag(double dx, double width) {
    final c = widget.controller;
    if (c == null) return;
    widget.onDragStateChanged?.call(true);
    _wasPlaying = c.value.isPlaying;
    if (_wasPlaying) c.pause();
    final f = _fractionFor(dx, width);
    setState(() => _dragFraction = f);
    _seek(f);
  }

  void _updateDrag(double dx, double width) {
    if (widget.controller == null) return;
    final f = _fractionFor(dx, width);
    setState(() => _dragFraction = f);
    _seek(f);
  }

  void _endDrag() {
    final c = widget.controller;
    if (c == null) return;
    setState(() => _dragFraction = null);
    if (_wasPlaying) c.play();
    widget.onDragStateChanged?.call(false);
  }

  Widget _buildThumb() {
    if (widget.useShip) {
      // Asset faces left; flip so it flies forward.
      return Transform.flip(
        flipX: true,
        child: Image.asset(
          'assets/images/planets/spaceship.png',
          width: _thumbWidth,
          height: _thumbHeight,
          fit: BoxFit.contain,
        ),
      );
    }
    return Container(
      width: _thumbWidth,
      height: _thumbHeight,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.brandCyan,
      ),
    );
  }

  Widget _buildTrack(double fraction, double width) {
    final usable = (width - _thumbWidth).clamp(0.0, double.infinity);
    final thumbLeft = usable * fraction;
    return SizedBox(
      // Circle thumb keeps a taller hit area than it looks.
      height: (widget.useShip ? _thumbHeight : 24) + 8,
      width: width,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.centerLeft,
        children: [
          Positioned(
            left: _thumbWidth / 2,
            right: _thumbWidth / 2,
            child: Container(
              height: _trackHeight,
              decoration: BoxDecoration(
                color: widget.trackColor.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(_trackHeight),
              ),
            ),
          ),
          Positioned(
            left: _thumbWidth / 2,
            child: Container(
              width: thumbLeft,
              height: _trackHeight,
              decoration: BoxDecoration(
                color: AppColors.brandCyan,
                borderRadius: BorderRadius.circular(_trackHeight),
              ),
            ),
          ),
          Positioned(left: thumbLeft, child: _buildThumb()),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _startDrag(d.localPosition.dx, width),
          onTapUp: (_) => _endDrag(),
          onHorizontalDragStart: (d) => _startDrag(d.localPosition.dx, width),
          onHorizontalDragUpdate: (d) => _updateDrag(d.localPosition.dx, width),
          onHorizontalDragEnd: (_) => _endDrag(),
          onHorizontalDragCancel: _endDrag,
          child: c == null
              ? _buildTrack(0, width)
              : ValueListenableBuilder<VideoPlayerValue>(
                  valueListenable: c,
                  builder: (context, value, _) {
                    final total = value.duration.inMilliseconds;
                    final played = total > 0
                        ? value.position.inMilliseconds / total
                        : 0.0;
                    return _buildTrack(
                      _dragFraction ?? played.clamp(0.0, 1.0),
                      width,
                    );
                  },
                ),
        );
      },
    );
  }
}

/// Fullscreen player: forces landscape, hides system bars and shows the video
/// at its native aspect ratio on black. Controls (close, play/pause and the
/// timeline) hide after a few seconds of playback and come back on tap.
/// Last known playback state of the fullscreen player, read by the card when
/// fullscreen closes (by the close button or the system back gesture).
class _PlaybackSnapshot {
  _PlaybackSnapshot({required this.position, required this.playing});

  Duration position;
  bool playing;

  /// True when fullscreen was closed with "Cerrar" (restart the video).
  bool reset = false;
}

class _FullscreenVideoPage extends StatefulWidget {
  const _FullscreenVideoPage({
    required this.controller,
    required this.snapshot,
  });

  final VideoPlayerController controller;
  final _PlaybackSnapshot snapshot;

  @override
  State<_FullscreenVideoPage> createState() => _FullscreenVideoPageState();
}

class _FullscreenVideoPageState extends State<_FullscreenVideoPage> {
  static const _autoHideDelay = Duration(seconds: 3);

  bool _controlsVisible = true;
  bool _scrubbing = false;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    OrientationLock.acquireLandscape();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    widget.controller.addListener(_onTick);
    _scheduleHide();
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    widget.controller.removeListener(_onTick);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    OrientationLock.releaseLandscape();
    super.dispose();
  }

  void _onTick() {
    final v = widget.controller.value;
    if (v.isInitialized) {
      widget.snapshot
        ..position = v.position
        ..playing = v.isPlaying;
    }
    if (mounted) setState(() {});
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(_autoHideDelay, () {
      if (!mounted) return;
      if (widget.controller.value.isPlaying && !_scrubbing) {
        setState(() => _controlsVisible = false);
      }
    });
  }

  void _showControls() {
    setState(() => _controlsVisible = true);
    _scheduleHide();
  }

  void _toggleControls() {
    if (_controlsVisible) {
      _hideTimer?.cancel();
      setState(() => _controlsVisible = false);
    } else {
      _showControls();
    }
  }

  void _togglePlay() {
    final c = widget.controller;
    c.value.isPlaying ? c.pause() : c.play();
    _showControls();
  }

  void _onScrubChanged(bool scrubbing) {
    _scrubbing = scrubbing;
    if (scrubbing) {
      _hideTimer?.cancel();
    } else {
      _scheduleHide();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final playing = c.value.isPlaying;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _toggleControls,
            child: Center(
              child: AspectRatio(
                aspectRatio: c.value.aspectRatio,
                child: VideoPlayer(c),
              ),
            ),
          ),
          IgnorePointer(
            ignoring: !_controlsVisible,
            child: AnimatedOpacity(
              opacity: _controlsVisible ? 1 : 0,
              duration: const Duration(milliseconds: 200),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Dim layer; tapping it hides the controls again.
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _toggleControls,
                    child: ColoredBox(
                      color: Colors.black.withValues(alpha: 0.3),
                    ),
                  ),
                  Center(
                    child: IconButton(
                      onPressed: _togglePlay,
                      iconSize: 64,
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black.withValues(alpha: 0.45),
                      ),
                      icon: Icon(
                        playing
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  SafeArea(
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: IconButton(
                          tooltip: 'Cerrar',
                          onPressed: () {
                            widget.snapshot.reset = true;
                            Navigator.of(context).pop();
                          },
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black.withValues(
                              alpha: 0.45,
                            ),
                          ),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                  SafeArea(
                    child: Align(
                      alignment: Alignment.topRight,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        // Same look as the card's expand button, mirrored
                        // icon, so it reads as "minimize" rather than "close".
                        child: Tooltip(
                          message: 'Minimizar',
                          child: GestureDetector(
                            onTap: () => Navigator.of(context).pop(),
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: AppColors.brandCyan,
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: const [
                                  BoxShadow(
                                    color: AppColors.brandCyanShadow,
                                    offset: Offset(0, 2),
                                    blurRadius: 0,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.close_fullscreen_rounded,
                                color: AppColors.surfaceWhite,
                                size: 18,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 24,
                    right: 24,
                    bottom: 8,
                    child: SafeArea(
                      top: false,
                      child: ShipTimelineScrubber(
                        controller: c,
                        trackColor: Colors.white,
                        useShip: false,
                        onDragStateChanged: _onScrubChanged,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
