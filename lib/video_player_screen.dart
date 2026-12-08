import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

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

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final isBokmal = Localizations.localeOf(context).languageCode == 'nb';
    final loadError = isBokmal
        ? 'Kunne ikke spille av videoen.'
        : 'Could not play the video.';
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(16),
            shrinkWrap: true,
            children: [
              if (controller == null)
                Text(
                  isBokmal
                      ? 'Åpne appen i nettleseren for å spille av videoen.'
                      : 'Open the app in a browser to play this video.',
                )
              else
                FutureBuilder<void>(
                  future: _initialization,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return Center(
                        child: CircularProgressIndicator(
                          semanticsLabel: isBokmal
                              ? 'Laster video'
                              : 'Loading video',
                        ),
                      );
                    }
                    if (snapshot.hasError) return Text(loadError);
                    return ValueListenableBuilder<VideoPlayerValue>(
                      valueListenable: controller,
                      child: VideoPlayer(controller),
                      builder: (context, value, player) {
                        if (value.hasError) return Text(loadError);
                        return _VideoWithControls(
                          controller: controller,
                          value: value,
                          isBokmal: isBokmal,
                          player: player!,
                        );
                      },
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VideoWithControls extends StatefulWidget {
  const _VideoWithControls({
    required this.controller,
    required this.value,
    required this.isBokmal,
    required this.player,
  });

  final VideoPlayerController controller;
  final VideoPlayerValue value;
  final bool isBokmal;
  final Widget player;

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
    aspectRatio: widget.value.aspectRatio,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(12),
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
                widget.player,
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
  });

  final VideoPlayerController controller;
  final VideoPlayerValue value;
  final bool isBokmal;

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
              ],
            ),
          ),
        ],
      ),
    );
  }
}
