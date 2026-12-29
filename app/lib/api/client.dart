// Dio client for /api/v1. Live builds pass API_BASE. Money writes send a fresh Idempotency-Key.
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

/// User-facing API failure with optional HTTP status and Laravel field errors.
class ApiException implements Exception {
  /// Builds an error that screens can show without parsing Dio payloads.
  ApiException({
    required this.message,
    this.status,
    this.fieldErrors = const {},
  });

  final String message;
  final int? status;
  final Map<String, List<String>> fieldErrors;

  /// True when the API rejected the bearer token or credentials.
  bool get unauthorized => status == 401;

  /// Returns the message so catch blocks can display it directly.
  @override
  String toString() => message;
}

/// Shared Dio client: attaches the stored token, maps errors, and signs out on 401.
class ApiClient {
  /// Configures timeouts, JSON Accept, and a request interceptor that adds Bearer auth.
  ApiClient() {
    dio = Dio(BaseOptions(
      baseUrl: _baseUrl(),
      headers: {'Accept': 'application/json'},
      connectTimeout: const Duration(seconds: 12),
      sendTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
    ));
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) async {
      // Session token lives in secure storage, not in memory-only prefs.
      final token = await readStored('token');
      if (token != null) {
        options.headers['Authorization'] = 'Bearer $token';
      }
      handler.next(options);
    }));
  }

  late final Dio dio;
  // Tokens and theme use the platform keychain / encrypted prefs.
  final storage = const FlutterSecureStorage(
    mOptions: MacOsOptions(useDataProtectionKeyChain: false),
  );
  final uuid = const Uuid();
  VoidCallback? onUnauthorized;

  /// Picks API_BASE from dart-define, else the Android emulator host, else localhost.
  String _baseUrl() {
    // Live builds pass --dart-define=API_BASE=https://host/api/v1
    const fromEnv = String.fromEnvironment('API_BASE');
    if (fromEnv.isNotEmpty) return fromEnv;
    if (!kIsWeb && Platform.isAndroid) {
      // Android emulator reaches the host machine at 10.0.2.2, not 127.0.0.1.
      return 'http://10.0.2.2:8080/api/v1';
    }
    return 'http://127.0.0.1:8080/api/v1';
  }

  /// POSTs JSON. Money writes pass [idempotent] so the request includes a fresh Idempotency-Key.
  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body, {bool idempotent = false}) async {
    return _guard(() async {
      final response = await dio.post(path, data: body, options: Options(headers: {
        // Fund, transfer, and withdraw send a fresh Idempotency-Key on each tap.
        if (idempotent) 'Idempotency-Key': uuid.v4(),
      }));
      return Map<String, dynamic>.from(response.data as Map);
    }, authRequest: path.startsWith('/auth/'));
  }

  /// GETs a path and returns the decoded JSON body.
  Future<dynamic> get(String path) async {
    return _guard(() async {
      final response = await dio.get(path);
      return response.data;
    }, authRequest: path.startsWith('/auth/'));
  }

  /// Runs a request, maps Dio failures, and signs out when a non-auth call returns 401.
  Future<T> _guard<T>(Future<T> Function() run, {required bool authRequest}) async {
    try {
      return await run();
    } on DioException catch (error) {
      final mapped = _map(error, authRequest: authRequest);
      if (mapped.unauthorized && !authRequest) {
        // Expired or revoked session: drop the token and send the user back to login.
        await logout();
        onUnauthorized?.call();
      }
      throw mapped;
    }
  }

  /// Turns a DioException into an [ApiException] with a short, user-facing message.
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

  /// Reads `message` or `error` from a JSON or short string response body.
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

  /// Normalizes Laravel `errors` into field name → message list.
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

  /// First validation message, used when a 422 has no top-level `message`.
  String? _firstFieldError(Map<String, List<String>> fieldErrors) {
    for (final messages in fieldErrors.values) {
      if (messages.isNotEmpty) return messages.first;
    }
    return null;
  }

  /// Persists the login token after password, OTP, or register succeeds.
  Future<void> saveSession(Map<String, dynamic> result) async {
    await writeStored('token', result['token'] as String);
  }

  /// Clears the stored bearer token. Callers then route to login.
  Future<void> logout() => deleteStored('token');

  /// True when a token is present in secure storage.
  Future<bool> get signedIn async => (await readStored('token')) != null;

  /// Reads a secure-storage key. Platform failures become a retryable [ApiException].
  Future<String?> readStored(String key) async {
    try {
      return await storage.read(key: key);
    } on PlatformException {
      throw ApiException(message: 'Could not read saved data on this device. Try again.');
    }
  }

  /// Writes a secure-storage key. Used for the session token and theme.
  Future<void> writeStored(String key, String value) async {
    try {
      await storage.write(key: key, value: value);
    } on PlatformException {
      throw ApiException(message: 'Could not save the session on this device. Try again.');
    }
  }

  /// Deletes a secure-storage key during logout or a 401 sign-out.
  Future<void> deleteStored(String key) async {
    try {
      await storage.delete(key: key);
    } on PlatformException {
      throw ApiException(message: 'Could not clear the saved session. Try again.');
    }
  }
}
