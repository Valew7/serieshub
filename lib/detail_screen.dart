import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'main.dart';
import 'nm_client.dart';
import 'player_screen.dart';

class DetailScreen extends StatefulWidget {
  final String id;
  final String ott;
  const DetailScreen({super.key, required this.id, required this.ott});
  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  Map<String, dynamic>? _d;
  String? _err;
  bool _otp = false;
  String? _season;
  int _page = 1;
  bool _loadingMore = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await client.detail(widget.id, widget.ott);
      if (!mounted) return;
      setState(() {
        _d = d;
        final s = d['season'] as List?;
        _season = s != null && s.isNotEmpty ? '${s[0]['id']}' : null;
      });
    } on OtpRequired {
      if (mounted) setState(() => _otp = true);
    } catch (e) {
      if (mounted) setState(() => _err = e.toString());
    }
  }

  Future<void> _more() async {
    if (_season == null || _loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final d = await client.moreEpisodes(_season!, widget.ott, _page + 1);
      final eps = (d['episodes'] as List?) ?? [];
      setState(() {
        (_d!['episodes'] as List).addAll(eps);
        _page++;
      });
    } catch (_) {} finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  void _play(String epId, String label) => Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => PlayerScreen(id: epId, ott: widget.ott, label: label)),
      );

  @override
  Widget build(BuildContext context) {
    if (_err != null) return Scaffold(appBar: AppBar(), body: Center(child: Text(_err!)));
    if (_d == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_otp) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Vuelve al inicio y pulsa Obtener código')),
      );
    }

    final backdrop = NmClient.img(_d!['main_poster'] ?? '', widget.id);
    final eps = (_d!['episodes'] as List?) ?? [];
    final seasons = (_d!['season'] as List?) ?? [];

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  CachedNetworkImage(imageUrl: backdrop, fit: BoxFit.cover),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0xFF0B0B0F)],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_d!['title'] ?? '',
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 6),
                  Text('${_d!['year'] ?? ''}  ·  ${_d!['runtime'] ?? ''}  ·  ${_d!['hdsd'] ?? ''}',
                      style: const TextStyle(color: Colors.white54, fontSize: 13)),
                  const SizedBox(height: 16),
                  if (seasons.length > 1)
                    Wrap(
                      spacing: 8,
                      children: seasons.map((s) {
                        final sel = '${s['id']}' == _season;
                        return ChoiceChip(
                          label: Text('${s['s']}'),
                          selected: sel,
                          onSelected: (_) => setState(() {
                            _season = '${s['id']}';
                            _page = 1;
                            _d!['episodes'] = [];
                          }),
                        );
                      }).toList(),
                    ),
                  const SizedBox(height: 12),
                  ...eps.map((e) {
                    final m = Map<String, dynamic>.from(e as Map);
                    final info = (m['info'] as List?)?.join(' · ') ?? '';
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CachedNetworkImage(
                        imageUrl: NmClient.img(_d!['ep_poster'] ?? '', '${m['id']}'),
                        width: 100,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => const Icon(Icons.play_circle),
                      ),
                      title: Text(m['t'] ?? ''),
                      subtitle: Text(info, style: const TextStyle(fontSize: 11)),
                      trailing: const Icon(Icons.play_arrow),
                      onTap: () => _play('${m['id']}', '${m['t'] ?? ''}'),
                    );
                  }),
                  if (_d!['nextPageShow'] == 1)
                    Center(
                      child: _loadingMore
                          ? const CircularProgressIndicator()
                          : TextButton(onPressed: _more, child: const Text('Más episodios')),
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