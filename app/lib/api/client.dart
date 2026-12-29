// Dio client for /api/v1. Live builds pass API_BASE. Money writes send a fresh Idempotency-Key.
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

class ApiException implements Exception {
  ApiException({
    required this.message,
    this.status,
    this.fieldErrors = const {},
  });

  final String message;
  final int? status;
  final Map<String, List<String>> fieldErrors;

  bool get unauthorized => status == 401;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient() {
    dio = Dio(BaseOptions(
      baseUrl: _baseUrl(),
      headers: {'Accept': 'application/json'},
      connectTimeout: const Duration(seconds: 12),
      sendTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
    ));
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) async {
      final token = await readStored('token');
      if (token != null) {
        options.headers['Authorization'] = 'Bearer $token';
      }
      handler.next(options);
    }));
  }

  late final Dio dio;
  final storage = const FlutterSecureStorage(
    mOptions: MacOsOptions(useDataProtectionKeyChain: false),
  );
  final uuid = const Uuid();
  VoidCallback? onUnauthorized;

  String _baseUrl() {
    const fromEnv = String.fromEnvironment('API_BASE');
    if (fromEnv.isNotEmpty) return fromEnv;
    if (!kIsWeb && Platform.isAndroid) {
      return 'http://10.0.2.2:8080/api/v1';
    }
    return 'http://127.0.0.1:8080/api/v1';
  }

  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body, {bool idempotent = false}) async {
    return _guard(() async {
      final response = await dio.post(path, data: body, options: Options(headers: {
        if (idempotent) 'Idempotency-Key': uuid.v4(),
      }));
      return Map<String, dynamic>.from(response.data as Map);
    }, authRequest: path.startsWith('/auth/'));
  }

  Future<dynamic> get(String path) async {
    return _guard(() async {
      final response = await dio.get(path);
      return response.data;
    }, authRequest: path.startsWith('/auth/'));
  }

  Future<T> _guard<T>(Future<T> Function() run, {required bool authRequest}) async {
    try {
      return await run();
    } on DioException catch (error) {
      final mapped = _map(error, authRequest: authRequest);
      if (mapped.unauthorized && !authRequest) {
        await logout();
        onUnauthorized?.call();
      }
      throw mapped;
    }
  }

  ApiException _map(DioException error, {required bool authRequest}) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return ApiException(message: 'The request timed out. Check your connection and try again.');
      case DioExceptionType.connectionError:
        return ApiException(message: 'Cannot reach ZelqoPay. Check that the API is running and try again.');
      case DioExceptionType.badCertificate:
        return ApiException(message: 'The API certificate could not be verified.');
      case DioExceptionType.cancel:
        return ApiException(message: 'The request was cancelled.');
      case DioExceptionType.badResponse:
      case DioExceptionType.unknown:
        break;
    }

    final status = error.response?.statusCode;
    final data = error.response?.data;
    final fieldErrors = _fieldErrors(data);
    final serverMessage = _serverMessage(data);

    if (status == 401) {
      return ApiException(
        status: status,
        message: serverMessage ?? (authRequest ? 'Those credentials did not match. Try again.' : 'Your session expired. Log in again.'),
        fieldErrors: fieldErrors,
      );
    }
    if (status == 403) {
      return ApiException(
        status: status,
        message: serverMessage ?? 'You do not have permission to do that.',
        fieldErrors: fieldErrors,
      );
    }
    if (status == 404) {
      return ApiException(
        status: status,
        message: serverMessage ?? 'That record could not be found.',
        fieldErrors: fieldErrors,
      );
    }
    if (status == 409) {
      return ApiException(
        status: status,
        message: serverMessage ?? 'That action conflicts with the current wallet state.',
        fieldErrors: fieldErrors,
      );
    }
    if (status == 422) {
      return ApiException(
        status: status,
        message: serverMessage ?? _firstFieldError(fieldErrors) ?? 'Check the form and try again.',
        fieldErrors: fieldErrors,
      );
    }
    if (status == 429) {
      return ApiException(
        status: status,
        message: serverMessage ?? 'Too many requests. Wait a moment and try again.',
        fieldErrors: fieldErrors,
      );
    }
    if (status != null && status >= 500) {
      return ApiException(
        status: status,
        message: 'ZelqoPay had a server problem. Try again shortly.',
        fieldErrors: fieldErrors,
      );
    }
    if (serverMessage != null) {
      return ApiException(status: status, message: serverMessage, fieldErrors: fieldErrors);
    }
    return ApiException(
      status: status,
      message: 'Something went wrong. Try again.',
      fieldErrors: fieldErrors,
    );
  }

  String? _serverMessage(dynamic data) {
    if (data is Map) {
      final message = data['message'];
      if (message is String && message.trim().isNotEmpty) return message.trim();
      final error = data['error'];
      if (error is String && error.trim().isNotEmpty) return error.trim();
    }
    if (data is String && data.trim().isNotEmpty && data.length < 180) {
      return data.trim();
    }
    return null;
  }

  Map<String, List<String>> _fieldErrors(dynamic data) {
    if (data is! Map || data['errors'] is! Map) return const {};
    final raw = Map<String, dynamic>.from(data['errors'] as Map);
    return raw.map((key, value) {
      if (value is List) {
        return MapEntry(key, value.map((item) => '$item').toList());
      }
      return MapEntry(key, ['$value']);
    });
  }

  String? _firstFieldError(Map<String, List<String>> fieldErrors) {
    for (final messages in fieldErrors.values) {
      if (messages.isNotEmpty) return messages.first;
    }
    return null;
  }

  Future<void> saveSession(Map<String, dynamic> result) async {
    await writeStored('token', result['token'] as String);
  }

  Future<void> logout() => deleteStored('token');

  Future<bool> get signedIn async => (await readStored('token')) != null;

  Future<String?> readStored(String key) async {
    try {
      return await storage.read(key: key);
    } on PlatformException {
      throw ApiException(message: 'Could not read saved data on this device. Try again.');
    }
  }

  Future<void> writeStored(String key, String value) async {
    try {
      await storage.write(key: key, value: value);
    } on PlatformException {
      throw ApiException(message: 'Could not save the session on this device. Try again.');
    }
  }

  Future<void> deleteStored(String key) async {
    try {
      await storage.delete(key: key);
    } on PlatformException {
      throw ApiException(message: 'Could not clear the saved session. Try again.');
    }
  }
}
