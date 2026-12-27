class ApiConfig {
  /// Ubah via --dart-define=API_BASE_URL=http://192.168.1.10/it_helpdesk_api/
  /// Default 10.0.2.2 menunjuk ke localhost laptop dari Android Emulator.
  static const String _rawBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2/it_helpdesk_api/',
  );

  static String get baseUrl {
    final trimmed = _rawBaseUrl.trim();
    if (trimmed.endsWith('/')) return trimmed;
    return '$trimmed/';
  }

  static Uri endpoint(String path, [Map<String, String>? query]) {
    final cleanPath = path.startsWith('/') ? path.substring(1) : path;
    final uri = Uri.parse('$baseUrl$cleanPath');
    if (query == null || query.isEmpty) return uri;
    return uri.replace(queryParameters: query);
  }

  static String? protectedImageUrl(String? relativePath, String? token) {
    if (relativePath == null || relativePath.isEmpty) return null;
    if (relativePath.startsWith('http://') || relativePath.startsWith('https://')) {
      return relativePath;
    }
    final clean = relativePath.startsWith('/') ? relativePath.substring(1) : relativePath;
    if (token == null || token.isEmpty) return '$baseUrl$clean';
    return '$baseUrl$clean?token=${Uri.encodeQueryComponent(token)}';
  }
}
