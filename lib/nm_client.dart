import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class OtpRequired implements Exception {}

class NmClient {
  static const _ua =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:132.0) Gecko/20100101 Firefox/132.0 /OS.GatuNewTV v1.0';
  static const _hosts = <String>[
    'https://tv.imgcdn.kim',
    'https://tv.net52.cc',
  ];

  String? _token;
  String _host = _hosts.first;

  static const Map<String, String> catalogs = {
    'nf': 'Netflix',
    'pv': 'Prime Video',
    'hs': 'Hotstar',
  };

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    _token = p.getString('nm_token');
  }

  Future<void> _save(String t) async {
    _token = t;
    final p = await SharedPreferences.getInstance();
    await p.setString('nm_token', t);
  }

  Future<void> clear() async {
    _token = null;
    final p = await SharedPreferences.getInstance();
    await p.remove('nm_token');
  }

  Map<String, String> _headers(String ott, {bool withToken = true}) {
    final h = <String, String>{
      'x-requested-with': 'NetmirrorNewTV v1.0',
      'User-Agent': _ua,
      'ott': ott,
      'Accept': 'application/json',
    };
    if (withToken && _token != null) h['usertoken'] = _token!;
    return h;
  }

  Future<dynamic> _get(String path, String ott, {bool withToken = true}) async {
    Object? last;
    for (final host in [_host, ..._hosts.where((h) => h != _host)]) {
      try {
        final r = await http
            .get(Uri.parse('$host/newtv/$path'), headers: _headers(ott, withToken: withToken))
            .timeout(const Duration(seconds: 20));
        if (r.statusCode >= 500) { last = 'HTTP ${r.statusCode}'; continue; }
        final body = utf8.decode(r.bodyBytes);
        final data = jsonDecode(body);
        _host = host;
        if (data is Map && data['status'] == 'otp') throw OtpRequired();
        return data;
      } catch (e) {
        if (e is OtpRequired) rethrow;
        last = e;
      }
    }
    throw Exception('Sin conexión: $last');
  }

  Future<String> otpImage() async {
    final d = await _get('otp.php', 'nf', withToken: false);
    return d['pub_msg_img']['img'] as String;
  }

  Future<void> submitOtp(String code) async {
    final r = await http.get(
      Uri.parse('$_host/newtv/otp.php'),
      headers: {
        'x-requested-with': 'NetmirrorNewTV v1.0',
        'User-Agent': _ua,
        'otp': code.trim(),
      },
    ).timeout(const Duration(seconds: 20));
    final d = jsonDecode(utf8.decode(r.bodyBytes));
    if (d['status'] == 'ok' && (d['usertoken'] as String?)?.isNotEmpty == true) {
      await _save(d['usertoken']);
    } else {
      throw Exception(d['error_msg'] ?? 'Código incorrecto');
    }
  }

  Future<Map<String, dynamic>> home(String ott) async =>
      Map<String, dynamic>.from(await _get('main.php', ott) as Map);

  Future<Map<String, dynamic>> detail(String id, String ott) async =>
      Map<String, dynamic>.from(await _get('post.php?id=$id', ott) as Map);

  Future<Map<String, dynamic>> moreEpisodes(String seasonId, String ott, int page) async =>
      Map<String, dynamic>.from(await _get('episodes.php?id=$seasonId&page=$page', ott) as Map);

  Future<List<Map<String, dynamic>>> search(String q, String ott) async {
    final d = await _get('search.php?s=${Uri.encodeQueryComponent(q)}', ott);
    if (d is String) return [];
    final list = (d['searchResult'] as List?) ?? [];
    return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<Map<String, dynamic>> resolve(String id, String ott) async =>
      Map<String, dynamic>.from(await _get('player.php?id=$id', ott) as Map);

  Map<String, String> streamHeaders() => {
        'Referer': 'https://net52.cc',
        'User-Agent': _ua,
      };

  static String img(String template, String id) =>
      template.replaceAll('------------------', id);
}