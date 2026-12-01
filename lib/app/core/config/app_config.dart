import 'dart:io';

final LiveUrl = 'https://greenwashco-backend.vercel.app/api';

final LocalUrl = Platform.isAndroid
    ? 'http://10.0.2.2:5001/api'
    : 'http://127.0.0.1:5001/api';

class AppConfig {
  static String get apiBaseUrl {
    return LiveUrl;
  }

  static String get socketBaseUrl {
    return LiveUrl.replaceAll('/api', '');
  }
}
