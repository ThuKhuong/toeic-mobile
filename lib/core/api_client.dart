// lib/core/api_client.dart
import 'package:dio/dio.dart';
import 'package:get_storage/get_storage.dart';
import 'api_config.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  const ApiException(this.message, {this.statusCode});
  @override
  String toString() => message;
}

class ApiClient {
  late final Dio _dio;
  final GetStorage _storage;

  ApiClient({GetStorage? storage, Dio? dio})
    : _storage = storage ?? GetStorage() {
    final base = resolveApiBaseUrl(
      storedBaseUrl: _storage.read('api_base_url'),
    );
    _dio =
        dio ??
        Dio(
          BaseOptions(
            baseUrl: base,
            connectTimeout: const Duration(seconds: 20),
            receiveTimeout: const Duration(seconds: 20),
            headers: {'Content-Type': 'application/json'},
          ),
        );
    _dio.options.baseUrl = base;

    // Them interceptor vao request de them token vao header
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final scope = options.extra['request_scope'] as Map<String, dynamic>;
          if (scope['token'] != _storage.read('auth_token') ||
              scope['user_id'] != _userId ||
              scope['realm'] != _realm ||
              scope['realm'] != base) {
            handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.cancel,
                message:
                    'Tài khoản hoặc máy chủ đã đổi; giữ bản nháp và mở lại bài.',
              ),
            );
            return;
          }
          final token = scope['token'];
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onResponse: (response, handler) {
          final scope =
              response.requestOptions.extra['request_scope']
                  as Map<String, dynamic>;
          if (scope['token'] != _storage.read('auth_token') ||
              scope['user_id'] != _userId ||
              scope['realm'] != _realm) {
            handler.reject(
              DioException(
                requestOptions: response.requestOptions,
                type: DioExceptionType.cancel,
                message: 'Bỏ qua phản hồi của phiên đăng nhập hoặc máy chủ cũ.',
              ),
            );
            return;
          }
          handler.next(response);
        },
        onError: (error, handler) {
          if (error.response?.statusCode == 401 &&
              !error.requestOptions.path.startsWith('/auth/') &&
              error.requestOptions.extra['request_scope']?['token'] ==
                  _storage.read('auth_token') &&
              error.requestOptions.extra['request_scope']?['user_id'] ==
                  _userId &&
              error.requestOptions.extra['request_scope']?['realm'] == _realm) {
            // Token expired, clear storage
            _storage.remove('auth_token');
            _storage.remove('user');
          }
          handler.next(error);
        },
      ),
    );
  }

  dynamic get _userId {
    final user = _storage.read('user');
    return user is Map ? user['user_id'] : null;
  }

  String get _realm =>
      resolveApiBaseUrl(storedBaseUrl: _storage.read('api_base_url'));
  Options _requestOptions() => Options(
    extra: {
      'request_scope': {
        'token': _storage.read('auth_token'),
        'user_id': _userId,
        'realm': _realm,
      },
    },
  );

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final response = await _dio.get(
        path,
        queryParameters: queryParameters,
        options: _requestOptions(),
      );
      return response.data;
    } on DioException catch (e) {
      throw ApiException(_handleError(e), statusCode: e.response?.statusCode);
    }
  }

  Future<dynamic> post(String path, Map<String, dynamic> data) async {
    try {
      final response = await _dio.post(
        path,
        data: data,
        options: _requestOptions(),
      );
      return response.data;
    } on DioException catch (e) {
      throw ApiException(_handleError(e), statusCode: e.response?.statusCode);
    }
  }

  Future<dynamic> put(String path, Map<String, dynamic> data) async {
    try {
      final response = await _dio.put(
        path,
        data: data,
        options: _requestOptions(),
      );
      return response.data;
    } on DioException catch (e) {
      throw ApiException(_handleError(e), statusCode: e.response?.statusCode);
    }
  }

  Future<dynamic> delete(String path) async {
    try {
      final response = await _dio.delete(path, options: _requestOptions());
      return response.data;
    } on DioException catch (e) {
      throw ApiException(_handleError(e), statusCode: e.response?.statusCode);
    }
  }

  String _handleError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
        return 'Connection timeout';
      case DioExceptionType.receiveTimeout:
        return 'Receive timeout';
      case DioExceptionType.badResponse:
        final statusCode = error.response?.statusCode;
        final data = error.response?.data;
        String message;
        if (data is Map) {
          final map = Map<String, dynamic>.from(data);
          dynamic m = map['message'] ?? map['error'];
          if (m == null) {
            final errs = map['errors'];
            if (errs is List && errs.isNotEmpty) {
              final first = errs.first;
              if (first is Map) {
                m = first['msg'] ?? first['message'] ?? first.values.first;
              } else {
                m = first;
              }
            } else if (errs is Map && errs.isNotEmpty) {
              final key = errs.keys.first;
              final val = errs[key];
              if (val is List && val.isNotEmpty) {
                m = val.first;
              } else {
                m = val;
              }
            }
          }
          message = m?.toString() ?? 'Unknown error';
        } else if (data is String) {
          message = data;
        } else {
          message = 'Unknown error';
        }
        return 'Server error ($statusCode): $message';
      case DioExceptionType.cancel:
        return 'Request cancelled';
      case DioExceptionType.connectionError:
        return 'Connection error';
      default:
        return 'Network error: ${error.message}';
    }
  }
}
