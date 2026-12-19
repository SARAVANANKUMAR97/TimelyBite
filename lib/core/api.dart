import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'mock_backend.dart';

class ApiException implements Exception {
  final String message;
  final bool offline;
  final int? status;
  ApiException(this.message, {this.offline = false, this.status});
  @override
  String toString() => message;
}

/// REST client that connects to the FastAPI backend (`backend/`) and
/// seamlessly falls back to [MockBackend] when running statically or offline.
class Api {
  static final ValueNotifier<bool> offline = ValueNotifier<bool>(false);
  static final ValueNotifier<bool> staticMode = ValueNotifier<bool>(false);

  String baseUrl = _defaultUrl();
  String? token;
  VoidCallback? onUnauthorized;
  SharedPreferences? _prefs;

  static String _defaultUrl() {
    const fromEnv = String.fromEnvironment('API_URL');
    if (fromEnv.isNotEmpty) return fromEnv;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://localhost:8000';
  }

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    baseUrl = _prefs!.getString('server_url') ?? baseUrl;
    token = _prefs!.getString('token');
    staticMode.value = _prefs!.getBool('static_mode') ?? false;
    if (token == 'static-demo-token') {
      staticMode.value = true;
    }
  }

  Future<void> setStaticMode(bool enabled) async {
    staticMode.value = enabled;
    await _prefs?.setBool('static_mode', enabled);
  }

  Future<void> setServer(String url) async {
    var u = url.trim();
    while (u.endsWith('/')) {
      u = u.substring(0, u.length - 1);
    }
    if (u.isEmpty) return;
    baseUrl = u;
    await _prefs?.setString('server_url', u);
  }

  Future<void> setToken(String? t) async {
    token = t;
    if (t == null) {
      await _prefs?.remove('token');
    } else {
      await _prefs?.setString('token', t);
    }
  }

  Future<void> clearCache() async {
    final p = _prefs;
    if (p == null) return;
    for (final k in p.getKeys().where((k) => k.startsWith('cache:')).toList()) {
      await p.remove(k);
    }
  }

  String get wsUrl => baseUrl.replaceFirst('http', 'ws');

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Uri _uri(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('$baseUrl$path');
    return (query == null || query.isEmpty) ? uri : uri.replace(queryParameters: query);
  }

  dynamic _decode(http.Response res) {
    final text = utf8.decode(res.bodyBytes);
    dynamic data;
    try {
      data = text.isEmpty ? null : jsonDecode(text);
    } catch (_) {
      data = null;
    }
    if (res.statusCode >= 200 && res.statusCode < 300) return data;
    var msg = 'Something went wrong (${res.statusCode})';
    if (data is Map && data['detail'] != null) {
      final d = data['detail'];
      if (d is String) {
        msg = d;
      } else if (d is List) {
        msg = 'Please check the details you entered.';
      }
    }
    if (res.statusCode == 401 && token != null) onUnauthorized?.call();
    throw ApiException(msg, status: res.statusCode);
  }

  Future<bool> pingBackend() async {
    try {
      final res = await http.get(_uri('/restaurants')).timeout(const Duration(seconds: 2));
      if (res.statusCode == 200) {
        staticMode.value = false;
        offline.value = false;
        return true;
      }
    } catch (_) {}
    return false;
  }

  Future<dynamic> get(String path, {Map<String, String>? query, bool cache = true}) async {
    if (staticMode.value) {
      return MockBackend.instance.handle('GET', path, query: query);
    }
    final uri = _uri(path, query);
    try {
      final res = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 4));
      final data = _decode(res);
      offline.value = false;
      return data;
    } on ApiException {
      rethrow;
    } catch (_) {
      // Backend unreachable -> switch seamlessly to static mock backend
      staticMode.value = true;
      offline.value = false;
      return MockBackend.instance.handle('GET', path, query: query);
    }
  }

  Future<dynamic> post(String path, [Map<String, dynamic>? body]) => _send('POST', path, body);
  Future<dynamic> put(String path, [Map<String, dynamic>? body]) => _send('PUT', path, body);

  Future<dynamic> _send(String method, String path, Map<String, dynamic>? body) async {
    if (staticMode.value) {
      return MockBackend.instance.handle(method, path, body: body);
    }
    final uri = _uri(path);
    try {
      final payload = jsonEncode(body ?? <String, dynamic>{});
      final res = await (method == 'PUT'
              ? http.put(uri, headers: _headers, body: payload)
              : http.post(uri, headers: _headers, body: payload))
          .timeout(const Duration(seconds: 5));
      final data = _decode(res);
      offline.value = false;
      return data;
    } on ApiException {
      rethrow;
    } catch (_) {
      staticMode.value = true;
      offline.value = false;
      return MockBackend.instance.handle(method, path, body: body);
    }
  }
}
