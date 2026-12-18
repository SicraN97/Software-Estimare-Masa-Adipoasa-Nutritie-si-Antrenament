import 'package:shared_preferences/shared_preferences.dart';

class BackendServerSettings {
  static const defaultBaseUrl = 'http://10.0.2.2:8000';
  static const _preferenceKey = 'backend_server_base_url';

  static Future<String> loadBaseUrl() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getString(_preferenceKey) ?? defaultBaseUrl;
  }

  static Future<bool> saveBaseUrl(String baseUrl) async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.setString(_preferenceKey, baseUrl);
  }
}
