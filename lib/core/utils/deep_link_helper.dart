class ParsedDeepLink {
  final String type; // 'match', 'team', 'championship', 'booking', 'stadium', 'payment-complete'
  final String id;
  final Map<String, String>? queryParams;

  const ParsedDeepLink({required this.type, required this.id, this.queryParams});

  String get routePath {
    if (type == 'payment-complete' || type == 'open') {
      return '/player/my-bookings';
    }
    if (id.isEmpty) {
      return '/$type';
    }
    if (type == 'collective') return '/collective/$id';
    final invite = queryParams?['invite'] == '1' && type == 'match';
    return '/$type/$id${invite ? '?invite=1' : ''}';
  }
}

/// معالج ومحلل الروابط العميقة الموحد لتطبيق VSP
class DeepLinkHelper {
  static final RegExp _validIdRegex = RegExp(r'^[a-zA-Z0-9\-_\s]+$');
  static const Set<String> _validTypes = {
    'match',
    'collective',
    'team',
    'championship',
    'booking',
    'stadium',
    'payment-complete',
    'open',
  };

  /// التحقق من روابط OAuth العائدة من مزودي الخدمة (Google / Apple)
  static bool isOAuthCallback(Uri uri) {
    if ((uri.scheme == 'io.supabase.fluttervsp' || uri.scheme == 'vspapp') &&
        uri.host == 'login-callback') {
      return true;
    }
    if (uri.host == 'vspapp.online' && uri.path.contains('callback')) {
      return true;
    }
    if (uri.fragment.contains('access_token') ||
        uri.fragment.contains('refresh_token') ||
        uri.fragment.contains('error') ||
        uri.queryParameters.containsKey('code') ||
        uri.queryParameters.containsKey('error') ||
        uri.path.contains('login-callback')) {
      return true;
    }
    return false;
  }

  /// تحليل وفحص أمان المعرف داخل الرابط العميق
  static ParsedDeepLink? parse(Uri uri) {
    try {
      String? type;
      String? id;

      if (uri.scheme == 'vspapp' || uri.scheme == 'io.supabase.fluttervsp') {
        type = uri.host.toLowerCase();
        if (uri.pathSegments.isNotEmpty) {
          id = uri.pathSegments.first;
        } else {
          id = uri.queryParameters['id'] ?? '';
        }
      } else if (uri.host == 'vspapp.online' || uri.host == 'vsp.app') {
        if (uri.pathSegments.length >= 2) {
          type = uri.pathSegments[0].toLowerCase();
          id = uri.pathSegments[1];
        } else if (uri.pathSegments.length == 1) {
          type = uri.pathSegments[0].toLowerCase();
          id = uri.queryParameters['id'] ?? '';
        }
      }

      if (type != null && _validTypes.contains(type)) {
        if (type == 'payment-complete' || type == 'open') {
          return ParsedDeepLink(type: type, id: '');
        }
        // Entity routes require a real ID. URI normalization can turn a
        // slash or dot-segment navigation into an empty path.
        if (id == null || id.trim().isEmpty || !_validIdRegex.hasMatch(id)) {
          return null;
        }
        return ParsedDeepLink(type: type, id: id, queryParams: uri.queryParameters);
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
