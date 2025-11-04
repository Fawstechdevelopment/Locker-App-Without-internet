import 'dart:io';

import 'package:locker/services/network_policy.dart';

class GuardedHttpOverrides extends HttpOverrides {
  bool _isLocalHost(String host) {
    final h = host.toLowerCase();
    if (h == 'localhost' || h == '127.0.0.1' || h.startsWith('192.168.4.1')) {
      return true;
    }
    if (h.startsWith('10.')) return true;
    if (h.startsWith('192.168.')) return true;
    if (h.startsWith('172.16.') ||
        h.startsWith('172.17.') ||
        h.startsWith('172.18.') ||
        h.startsWith('172.19.') ||
        h.startsWith('172.20.') ||
        h.startsWith('172.21.') ||
        h.startsWith('172.22.') ||
        h.startsWith('172.23.') ||
        h.startsWith('172.24.') ||
        h.startsWith('172.25.') ||
        h.startsWith('172.26.') ||
        h.startsWith('172.27.') ||
        h.startsWith('172.28.') ||
        h.startsWith('172.29.') ||
        h.startsWith('172.30.') ||
        h.startsWith('172.31.')) {
      return true;
    }
    if (h.endsWith('.local') || h.endsWith('.lan')) return true;
    return false;
  }

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(context);
    client.findProxy = (Uri url) {
      final host = url.host;
      final allowExternal = NetworkPolicy.instance.isExternalAllowed;
      if (!allowExternal && !_isLocalHost(host)) {
        throw SocketException('External network blocked by guard: $url');
      }
      return 'DIRECT';
    };
    return client;
  }
}