import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'main.dart';
import 'nm_client.dart';

class PlayerScreen extends StatefulWidget {
  final String id;
  final String ott;
  final String label;
  const PlayerScreen({super.key, required this.id, required this.ott, required this.label});
  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  VideoPlayerController? _c;
  String? _err;
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations(
        [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersive);
    _start();
  }

  Future<void> _start() async {
    setState(() { _busy = true; _err = null; });
    try {
      final r = await client.resolve(widget.id, widget.ott);
      final link = r['video_link'] as String?;
      if (link == null || link.isEmpty) throw Exception('Enlace no disponible');
      final c = VideoPlayerController.networkUrl(
        Uri.parse(link),
        httpHeaders: client.streamHeaders(),
      );
      await c.initialize();
      await c.play();
      if (!mounted) return;
      setState(() { _c = c; _busy = false; });
    } catch (e) {
      if (mounted) setState(() { _err = '$e'; _busy = false; });
    }
  }

  @override
  void dispose() {
    _c?.dispose();
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: _busy
            ? const Center(child: CircularProgressIndicator())
            : _err != null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_err!, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        FilledButton(onPressed: _start, child: const Text('Reintentar')),
                      ],
                    ),
                  )
                : Stack(
                    children: [
                      Center(
                        child: AspectRatio(
                          aspectRatio: _c!.value.aspectRatio,
                          child: VideoPlayer(_c!),
                        ),
                      ),
                      Positioned(
                        left: 0, right: 0, bottom: 0,
                        child: VideoProgressIndicator(_c!, allowScrubbing: true),
                      ),
                      Positioned(
                        top: 8, left: 8,
                        child: IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                      Positioned(
                        top: 16, left: 56,
                        child: Text(widget.label,
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      Positioned(
                        bottom: 24, right: 16,
                        child: ValueListenableBuilder<VideoPlayerValue>(
                          valueListenable: _c!,
                          builder: (_, v, __) => IconButton(
                            icon: Icon(v.isPlaying ? Icons.pause : Icons.play_arrow, size: 32),
                            onPressed: () => v.isPlaying ? _c!.pause() : _c!.play(),
                          ),
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}