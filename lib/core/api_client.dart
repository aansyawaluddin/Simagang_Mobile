import 'package:dio/dio.dart';
import 'package:provider/provider.dart';
import '../main.dart';
import '../features/auth/providers/auth_provider.dart';
import 'storage.dart';
import 'constants.dart';

class ApiClient {
  static final Dio _dio = Dio(BaseOptions(
    baseUrl:        ApiConstants.baseUrl,
    connectTimeout: const Duration(seconds: 60),
    receiveTimeout: const Duration(seconds: 120),
    headers:        {'Accept': 'application/json'},
  ));

  static bool _initialized = false;

  static void init() {
    if (_initialized) return;
    _initialized = true;

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await AppStorage.getToken();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (DioException error, handler) async {
        if (error.response?.statusCode == 401) {
          await AppStorage.clearAll();
          final context = navigatorKey.currentContext;
          if (context != null) {
            Provider.of<AuthProvider>(context, listen: false).clearLocalAuth();
          }
        }
        handler.next(error);
      },
    ));
  }

  static Dio get instance {
    if (!_initialized) init();
    return _dio;
  }
}
