import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Shared tutorial video card used in Onboarding Tutorial, Tuto Enseñanza, and Tuto Repaso.
/// Attempts to play [videoAssetPath] via `video_player` and gracefully falls back to the
/// Figma thumbnail + fullscreen preview if the local `.mp4` has not been placed yet.
class TutorialVideoCard extends StatefulWidget {
  const TutorialVideoCard({
    super.key,
    required this.videoAssetPath,
    this.caption = '“Cada planeta tiene nuevas palabras por descubrir”',
    this.thumbnailAsset = 'assets/images/tutorial_thumb.png',
  });

  final String videoAssetPath;
  final String caption;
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
      _openFullscreenModal();
    }
  }

  void _openFullscreenModal() {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.85),
      builder: (context) => _FullscreenVideoDialog(
        thumbnailAsset: widget.thumbnailAsset,
        caption: widget.caption,
        controller: _isInitialized ? _controller : null,
        videoAssetPath: widget.videoAssetPath,
      ),
    );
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
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          height: 250,
          width: double.infinity,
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
                Image.asset(
                  widget.thumbnailAsset,
                  fit: BoxFit.cover,
                ),
              // Subtle dark scrim at bottom for subtitle legibility
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.15),
                      Colors.black.withValues(alpha: 0.55),
                    ],
                  ),
                ),
              ),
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
                        border: Border.all(color: AppColors.brandPink, width: 3),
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
              // Caption bottom
              Positioned(
                left: 16,
                right: 16,
                bottom: 14,
                child: Text(
                  widget.caption,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption(
                    color: AppColors.surfaceWhite,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FullscreenVideoDialog extends StatelessWidget {
  const _FullscreenVideoDialog({
    required this.thumbnailAsset,
    required this.caption,
    required this.videoAssetPath,
    this.controller,
  });

  final String thumbnailAsset;
  final String caption;
  final String videoAssetPath;
  final VideoPlayerController? controller;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surfaceNight,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppColors.brandCyan, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Vista Tutorial',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.headingMedium(),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, color: AppColors.surfaceWhite),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: controller != null
                    ? VideoPlayer(controller!)
                    : Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(thumbnailAsset, fit: BoxFit.cover),
                          Container(
                            color: Colors.black.withValues(alpha: 0.35),
                            alignment: Alignment.center,
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.play_circle_filled_rounded,
                                  color: AppColors.brandCyan,
                                  size: 64,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  caption,
                                  textAlign: TextAlign.center,
                                  style: AppTypography.bodyBold(fontSize: 14),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Listo para reproducir $videoAssetPath',
                                  textAlign: TextAlign.center,
                                  style: AppTypography.caption(),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
