// lib/core/api_client.dart
import 'package:dio/dio.dart';
import 'package:get_storage/get_storage.dart';
import 'package:flutter/foundation.dart';
import 'dart:io' show Platform;

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  const ApiException(this.message, {this.statusCode});
  @override
  String toString() => message;
}

class ApiClient {
  late final Dio _dio;
  final GetStorage _storage = GetStorage();

  ApiClient() {
    final override = _storage.read('api_base_url');
    const configured = String.fromEnvironment('API_BASE_URL');
    final base = configured.isNotEmpty
        ? configured
        : override is String && override.isNotEmpty
        ? override
        : _defaultBaseUrl();
    _dio = Dio(
      BaseOptions(
        baseUrl: base,
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 20),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    // Them interceptor vao request de them token vao header
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = _storage.read('auth_token');
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) {
          if (error.response?.statusCode == 401 &&
              !error.requestOptions.path.startsWith('/auth/')) {
            // Token expired, clear storage
            _storage.remove('auth_token');
            _storage.remove('user');
          }
          handler.next(error);
        },
      ),
    );
  }

  String _defaultBaseUrl() {
    if (kIsWeb) return 'http://localhost:3000/api';
    if (Platform.isAndroid) return 'http://10.0.2.2:3000/api';
    return 'http://localhost:3000/api';
  }

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final response = await _dio.get(path, queryParameters: queryParameters);
      return response.data;
    } on DioException catch (e) {
      throw ApiException(_handleError(e), statusCode: e.response?.statusCode);
    }
  }

  Future<dynamic> post(String path, Map<String, dynamic> data) async {
    try {
      final response = await _dio.post(path, data: data);
      return response.data;
    } on DioException catch (e) {
      throw ApiException(_handleError(e), statusCode: e.response?.statusCode);
    }
  }

  Future<dynamic> put(String path, Map<String, dynamic> data) async {
    try {
      final response = await _dio.put(path, data: data);
      return response.data;
    } on DioException catch (e) {
      throw ApiException(_handleError(e), statusCode: e.response?.statusCode);
    }
  }

  Future<dynamic> delete(String path) async {
    try {
      final response = await _dio.delete(path);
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
