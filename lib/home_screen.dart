import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'main.dart';
import 'nm_client.dart';
import 'detail_screen.dart';
import 'search_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _ott = 'nf';
  Map<String, dynamic>? _data;
  String? _error;
  bool _otp = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _error = null; _otp = false; });
    try {
      final d = await client.home(_ott);
      if (mounted) setState(() => _data = d);
    } on OtpRequired {
      if (mounted) setState(() => _otp = true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Future<void> _showOtp() async {
    try {
      final url = await client.otpImage();
      if (!mounted) return;
      final ctrl = TextEditingController();
      await showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: const Color(0xFF1A1A20),
          title: const Text('Código de acceso'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Escribe los 6 dígitos de la imagen',
                  style: TextStyle(fontSize: 13)),
              const SizedBox(height: 12),
              CachedNetworkImage(imageUrl: url, height: 90),
              TextField(
                controller: ctrl,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: const InputDecoration(hintText: '000000'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () async {
                try {
                  await client.submitOtp(ctrl.text);
                  if (context.mounted) Navigator.pop(context);
                  _load();
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
                  }
                }
              },
              child: const Text('Entrar'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  void _open(String id) => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => DetailScreen(id: id, ott: _ott)),
      );

  @override
  Widget build(BuildContext context) {
    final rows = (_data?['post'] as List?) ?? [];
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('SeriesHub',
            style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFFE50914), fontSize: 22)),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => SearchScreen(ott: _ott))),
          ),
        ],
      ),
      body: _otp
          ? _center(const Text('Necesitas un código de acceso'), _showOtp, 'Obtener código')
          : _error != null
              ? _center(Text(_error!), _load, 'Reintentar')
              : _data == null
                  ? const Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        itemCount: rows.length + 1,
                        itemBuilder: (c, i) {
                          if (i == 0) return _catalogBar();
                          final row = Map<String, dynamic>.from(rows[i - 1] as Map);
                          final ids = (row['ids'] as List?)?.cast<String>() ?? [];
                          final layout = row['layout'] ?? 'h';
                          final tpl = layout == 'v' ? _data!['imgcdn_v'] : _data!['imgcdn_h'];
                          final title = row['t'] ?? row['title'] ?? '';
                          if (ids.isEmpty || tpl == null) return const SizedBox.shrink();
                          return _row(title, ids, tpl);
                        },
                      ),
                    ),
    );
  }

  Widget _catalogBar() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: NmClient.catalogs.entries.map((e) {
            final sel = e.key == _ott;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(e.value),
                selected: sel,
                onSelected: (_) {
                  setState(() { _ott = e.key; _data = null; });
                  _load();
                },
              ),
            );
          }).toList(),
        ),
      );

  Widget _row(String title, List<String> ids, String tpl) {
    final tall = tpl.contains('/v/');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 16, 14, 8),
            child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
        SizedBox(
          height: tall ? 210 : 130,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            itemCount: ids.length,
            itemBuilder: (c, i) {
              final id = ids[i];
              return GestureDetector(
                onTap: () => _open(id),
                child: Container(
                  width: tall ? 140 : 190,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: CachedNetworkImage(
                      imageUrl: NmClient.img(tpl, id),
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(color: const Color(0xFF1A1A20)),
                      errorWidget: (_, __, ___) =>
                          Container(color: const Color(0xFF1A1A20), child: const Icon(Icons.movie)),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _center(Widget child, VoidCallback action, String label) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            child,
            const SizedBox(height: 16),
            FilledButton(onPressed: action, child: Text(label)),
          ],
        ),
      );
}