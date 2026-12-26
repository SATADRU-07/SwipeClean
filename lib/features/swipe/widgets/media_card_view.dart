import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:video_player/video_player.dart';

import '../../../core/theme/app_colors.dart';

String formatVideoDuration(int seconds) {
  final mins = seconds ~/ 60;
  final secs = seconds % 60;
  return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
}

class MediaCardView extends StatefulWidget {
  const MediaCardView({
    super.key,
    required this.asset,
    required this.isActive,
  });

  final AssetEntity asset;
  final bool isActive;

  @override
  State<MediaCardView> createState() => _MediaCardViewState();
}

class _MediaCardViewState extends State<MediaCardView>
    with WidgetsBindingObserver {
  Future<Uint8List?>? _thumbnailFuture;
  VideoPlayerController? _videoController;
  bool _isVideoPlaying = false;
  bool _isVideoMuted = false;
  bool _videoError = false;
  bool _videoLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadThumbnail();
  }

  @override
  void didUpdateWidget(covariant MediaCardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.asset.id != widget.asset.id) {
      _disposeVideo();
      _loadThumbnail();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _videoController?.pause();
      if (mounted) setState(() => _isVideoPlaying = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _disposeVideo();
    super.dispose();
  }

  void _loadThumbnail() {
    _thumbnailFuture = widget.asset.thumbnailDataWithSize(
      const ThumbnailSize(900, 1200),
      quality: 85,
    );
  }

  void _disposeVideo() {
    final controller = _videoController;
    _videoController = null;
    _isVideoPlaying = false;
    _videoError = false;
    _videoLoading = false;
    controller?.dispose();
  }

  Future<void> _startVideoPlayback() async {
    if (_videoLoading) return;
    if (_videoController != null) {
      if (_videoController!.value.isPlaying) {
        await _videoController!.pause();
        if (mounted) setState(() => _isVideoPlaying = false);
      } else {
        await _videoController!.play();
        if (mounted) setState(() => _isVideoPlaying = true);
      }
      return;
    }

    setState(() {
      _videoLoading = true;
      _videoError = false;
    });

    try {
      final file = await widget.asset.file;
      if (file == null || !mounted) {
        if (mounted) {
          setState(() {
            _videoLoading = false;
            _videoError = true;
          });
        }
        return;
      }

      final controller = VideoPlayerController.file(file);
      await controller.initialize();
      await controller.setLooping(true);
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _videoController = controller;
        _videoLoading = false;
        _isVideoPlaying = true;
      });
      await controller.play();
    } catch (_) {
      if (mounted) {
        setState(() {
          _videoLoading = false;
          _videoError = true;
        });
      }
    }
  }

  Future<void> _openFullScreenPhoto() async {
    final file = await widget.asset.file;
    if (file == null || !mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                minScale: 1.0,
                maxScale: 4.0,
                child: Image.file(file, fit: BoxFit.contain),
              ),
            ),
            Positioned(
              top: 40,
              right: 16,
              child: IconButton(
                icon: const Icon(Icons.close_rounded, color: Colors.white, size: 28),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isVideo = widget.asset.type == AssetType.video;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.borderGlow, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryViolet.withValues(alpha: 0.2),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_videoController != null && _videoController!.value.isInitialized)
              FittedBox(
                fit: BoxFit.contain,
                child: SizedBox(
                  width: _videoController!.value.size.width,
                  height: _videoController!.value.size.height,
                  child: VideoPlayer(_videoController!),
                ),
              )
            else
              FutureBuilder<Uint8List?>(
                future: _thumbnailFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.secondaryPurple,
                      ),
                    );
                  }
                  final bytes = snapshot.data;
                  if (bytes == null) {
                    return const Center(
                      child: Icon(
                        Icons.broken_image_outlined,
                        color: AppColors.textMuted,
                        size: 56,
                      ),
                    );
                  }
                  return GestureDetector(
                    onTap: !isVideo && widget.isActive ? _openFullScreenPhoto : null,
                    child: Image.memory(
                      bytes,
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                    ),
                  );
                },
              ),
            if (isVideo) ...[
              Positioned(
                top: 14,
                left: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.background.withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.videocam_rounded,
                        color: AppColors.pinkAccent,
                        size: 15,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        formatVideoDuration(widget.asset.duration),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Center(
                child: _videoLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : _videoError
                        ? Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.background.withValues(alpha: 0.8),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'Video playback unavailable',
                              style: TextStyle(color: AppColors.delete, fontSize: 12),
                            ),
                          )
                        : GestureDetector(
                            onTap: _startVideoPlayback,
                            child: Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: AppColors.background.withValues(alpha: 0.65),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  width: 1.5,
                                ),
                              ),
                              child: Icon(
                                _isVideoPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                color: Colors.white,
                                size: 36,
                              ),
                            ),
                          ),
              ),
              if (_videoController != null && _videoController!.value.isInitialized)
                Positioned(
                  bottom: 12,
                  right: 12,
                  child: IconButton(
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.background.withValues(alpha: 0.75),
                    ),
                    icon: Icon(
                      _isVideoMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                      color: Colors.white,
                    ),
                    onPressed: () {
                      final next = !_isVideoMuted;
                      _videoController!.setVolume(next ? 0.0 : 1.0);
                      setState(() => _isVideoMuted = next);
                    },
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
