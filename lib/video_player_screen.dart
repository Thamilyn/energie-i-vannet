import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

String _landscapeLabel(bool isBokmal, bool landscape) => landscape
    ? (isBokmal ? 'Avslutt liggende visning' : 'Exit landscape')
    : (isBokmal ? 'Liggende visning' : 'Landscape mode');

class VideoPlayerScreen extends StatefulWidget {
  const VideoPlayerScreen({
    super.key,
    required this.title,
    required this.assetPath,
    this.onCompleted,
  });

  final String title;
  final String assetPath;
  final VoidCallback? onCompleted;

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  VideoPlayerController? _controller;
  Future<void>? _initialization;
  bool _reportedCompletion = false;
  bool _landscape = false;

  bool get _supportsOrientationLock =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  bool get _supportsPlayback =>
      kIsWeb ||
      switch (defaultTargetPlatform) {
        TargetPlatform.android ||
        TargetPlatform.iOS ||
        TargetPlatform.macOS => true,
        _ => false,
      };

  @override
  void initState() {
    super.initState();
    if (_supportsPlayback) _loadVideo();
  }

  @override
  void didUpdateWidget(covariant VideoPlayerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_supportsPlayback && oldWidget.assetPath != widget.assetPath) {
      _loadVideo();
    }
  }

  void _loadVideo() {
    _controller?.dispose();
    _reportedCompletion = false;
    final controller = VideoPlayerController.asset(widget.assetPath);
    _controller = controller;
    _initialization = controller.initialize();
    if (widget.onCompleted != null) controller.addListener(_checkCompletion);
  }

  void _checkCompletion() {
    if (_reportedCompletion || _controller?.value.isCompleted != true) return;
    _reportedCompletion = true;
    widget.onCompleted?.call();
  }

  void _setLandscape(bool enabled) {
    setState(() => _landscape = enabled);
    _applyOrientation(enabled);
  }

  void _applyOrientation(bool landscape) {
    if (!_supportsOrientationLock) return;
    unawaited(
      SystemChrome.setPreferredOrientations(
        landscape
            ? const [
                DeviceOrientation.landscapeLeft,
                DeviceOrientation.landscapeRight,
              ]
            : const [],
      ),
    );
  }

  @override
  void dispose() {
    if (_landscape) _applyOrientation(false);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<void>(
      canPop: !_landscape,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _landscape) _setLandscape(false);
      },
      child: CallbackShortcuts(
        bindings: {
          if (_landscape)
            const SingleActivator(LogicalKeyboardKey.escape): () =>
                _setLandscape(false),
        },
        child: Scaffold(
          appBar: _landscape ? null : AppBar(title: Text(widget.title)),
          backgroundColor: _landscape ? Colors.black : null,
          body: SafeArea(
            top: _landscape,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final size = constraints.biggest;
                // Rotate the player itself if the device stays in portrait.
                final rotate = _landscape && size.height > size.width;
                final viewportRatio = size.isEmpty
                    ? null
                    : (rotate ? size.flipped : size).aspectRatio;
                return RotatedBox(
                  quarterTurns: rotate ? 1 : 0,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: _landscape ? double.infinity : 760,
                      ),
                      child: SingleChildScrollView(
                        physics: _landscape
                            ? const NeverScrollableScrollPhysics()
                            : null,
                        padding: _landscape
                            ? EdgeInsets.zero
                            : const EdgeInsets.all(16),
                        child: _buildVideo(
                          context,
                          viewportRatio: _landscape ? viewportRatio : null,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVideo(BuildContext context, {required double? viewportRatio}) {
    final controller = _controller;
    final isBokmal = Localizations.localeOf(context).languageCode == 'nb';
    if (controller == null) {
      return Text(
        isBokmal
            ? 'Åpne appen i nettleseren for å spille av videoen.'
            : 'Open the app in a browser to play this video.',
      );
    }
    Widget loadError() {
      final message = Text(
        isBokmal
            ? 'Kunne ikke spille av videoen.'
            : 'Could not play the video.',
      );
      if (!_landscape) return message;
      return Column(
        children: [
          message,
          TextButton(
            onPressed: () => _setLandscape(false),
            child: Text(_landscapeLabel(isBokmal, true)),
          ),
        ],
      );
    }

    return FutureBuilder<void>(
      future: _initialization,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Center(
            child: CircularProgressIndicator(
              semanticsLabel: isBokmal ? 'Laster video' : 'Loading video',
            ),
          );
        }
        if (snapshot.hasError) return loadError();
        return ValueListenableBuilder<VideoPlayerValue>(
          valueListenable: controller,
          child: VideoPlayer(controller),
          builder: (context, value, player) {
            if (value.hasError) return loadError();
            return _VideoWithControls(
              controller: controller,
              value: value,
              isBokmal: isBokmal,
              player: player!,
              viewportRatio: viewportRatio,
              onToggleLandscape: () => _setLandscape(!_landscape),
            );
          },
        );
      },
    );
  }
}

class _VideoWithControls extends StatefulWidget {
  const _VideoWithControls({
    required this.controller,
    required this.value,
    required this.isBokmal,
    required this.player,
    required this.viewportRatio,
    required this.onToggleLandscape,
  });

  final VideoPlayerController controller;
  final VideoPlayerValue value;
  final bool isBokmal;
  final Widget player;
  final double? viewportRatio;
  final VoidCallback onToggleLandscape;

  @override
  State<_VideoWithControls> createState() => _VideoWithControlsState();
}

class _VideoWithControlsState extends State<_VideoWithControls> {
  static const _controlsTimeout = Duration(seconds: 3);
  final _activePointers = <int>{};
  Timer? _hideTimer;
  bool _showControls = true;

  @override
  void initState() {
    super.initState();
    _scheduleHide();
  }

  @override
  void didUpdateWidget(covariant _VideoWithControls oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value.isPlaying != widget.value.isPlaying ||
        oldWidget.controller != widget.controller) {
      _showControls = true;
      _scheduleHide();
    }
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    if (!widget.value.isPlaying || _activePointers.isNotEmpty) return;
    _hideTimer = Timer(_controlsTimeout, () {
      setState(() => _showControls = false);
    });
  }

  void _revealControls() {
    if (!_showControls) setState(() => _showControls = true);
    _scheduleHide();
  }

  void _releasePointer(PointerEvent event) {
    _activePointers.remove(event.pointer);
    _scheduleHide();
  }

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: widget.viewportRatio ?? widget.value.aspectRatio,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(
        widget.viewportRatio == null ? 12 : 0,
      ),
      child: Focus(
        onFocusChange: (focused) {
          if (focused) _revealControls();
        },
        onKeyEvent: (_, _) {
          _revealControls();
          return KeyEventResult.ignored;
        },
        child: MouseRegion(
          onEnter: (_) => _revealControls(),
          onHover: (_) => _revealControls(),
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (event) {
              _activePointers.add(event.pointer);
              _revealControls();
            },
            onPointerUp: _releasePointer,
            onPointerCancel: _releasePointer,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Center(
                  child: AspectRatio(
                    aspectRatio: widget.value.aspectRatio,
                    child: widget.player,
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: IgnorePointer(
                    ignoring: !_showControls,
                    child: ExcludeFocus(
                      excluding: !_showControls,
                      child: ExcludeSemantics(
                        excluding: !_showControls,
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 180),
                          opacity: _showControls ? 1 : 0,
                          child: _PlaybackControls(
                            controller: widget.controller,
                            value: widget.value,
                            isBokmal: widget.isBokmal,
                            landscape: widget.viewportRatio != null,
                            onToggleLandscape: widget.onToggleLandscape,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _PlaybackControls extends StatelessWidget {
  const _PlaybackControls({
    required this.controller,
    required this.value,
    required this.isBokmal,
    required this.landscape,
    required this.onToggleLandscape,
  });

  final VideoPlayerController controller;
  final VideoPlayerValue value;
  final bool isBokmal;
  final bool landscape;
  final VoidCallback onToggleLandscape;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final volumeLabel = isBokmal ? 'Volum' : 'Volume';
    return Material(
      color: colors.scrim.withValues(alpha: 0.78),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          VideoProgressIndicator(
            controller,
            allowScrubbing: true,
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            colors: VideoProgressColors(
              playedColor: colors.primary,
              bufferedColor: colors.onSurface.withValues(alpha: 0.38),
              backgroundColor: colors.onSurface.withValues(alpha: 0.20),
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 4, end: 12),
            child: Row(
              children: [
                IconButton(
                  tooltip: value.isPlaying
                      ? (isBokmal ? 'Sett på pause' : 'Pause')
                      : (isBokmal ? 'Spill av' : 'Play'),
                  onPressed: value.isPlaying
                      ? controller.pause
                      : controller.play,
                  icon: Icon(value.isPlaying ? Icons.pause : Icons.play_arrow),
                ),
                Tooltip(
                  message: volumeLabel,
                  excludeFromSemantics: true,
                  child: Icon(
                    value.volume == 0 ? Icons.volume_off : Icons.volume_up,
                    size: 20,
                  ),
                ),
                Flexible(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 128),
                    child: Slider(
                      value: value.volume,
                      onChanged: controller.setVolume,
                      semanticFormatterCallback: (volume) =>
                          '$volumeLabel ${(volume * 100).round()}%',
                    ),
                  ),
                ),
                ExcludeSemantics(
                  child: Text(
                    '${(value.volume * 100).round()}%',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: _landscapeLabel(isBokmal, landscape),
                  onPressed: onToggleLandscape,
                  icon: Icon(
                    landscape ? Icons.fullscreen_exit : Icons.fullscreen,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
