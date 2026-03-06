import 'package:dio/dio.dart';

/// Base class for network exceptions.
sealed class NetworkException implements Exception {
  final String message;
  final int? statusCode;

  const NetworkException({
    required this.message,
    this.statusCode,
  });

  @override
  String toString() => 'NetworkException: $message (status: $statusCode)';
}

/// Exception for server errors (5xx).
class ServerException extends NetworkException {
  const ServerException({
    super.message = 'Server error occurred',
    super.statusCode,
  });
}

/// Exception for client errors (4xx).
class ClientException extends NetworkException {
  const ClientException({
    super.message = 'Client error occurred',
    super.statusCode,
  });
}

/// Exception for unauthorized requests (401).
class UnauthorizedException extends NetworkException {
  const UnauthorizedException({
    super.message = 'Unauthorized access',
    super.statusCode = 401,
  });
}

/// Exception for forbidden requests (403).
class ForbiddenException extends NetworkException {
  const ForbiddenException({
    super.message = 'Access forbidden',
    super.statusCode = 403,
  });
}

/// Exception for not found errors (404).
class NotFoundException extends NetworkException {
  const NotFoundException({
    super.message = 'Resource not found',
    super.statusCode = 404,
  });
}

/// Exception for connection errors.
class ConnectionException extends NetworkException {
  const ConnectionException({
    super.message = 'Connection failed',
  });
}

/// Exception for timeout errors.
class TimeoutException extends NetworkException {
  const TimeoutException({
    super.message = 'Request timed out',
  });
}

/// Exception for cancelled requests.
class CancelledException extends NetworkException {
  const CancelledException({
    super.message = 'Request was cancelled',
  });
}

/// Exception for unknown errors.
class UnknownException extends NetworkException {
  const UnknownException({
    super.message = 'An unknown error occurred',
  });
}

/// Helper class to handle DioException and convert to NetworkException.
class NetworkExceptionHandler {
  static NetworkException handleException(dynamic error) {
    if (error is DioException) {
      return _handleDioException(error);
    }
    return UnknownException(message: error.toString());
  }

  static NetworkException _handleDioException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const TimeoutException();

      case DioExceptionType.connectionError:
        return const ConnectionException();

      case DioExceptionType.cancel:
        return const CancelledException();

      case DioExceptionType.badResponse:
        return _handleStatusCode(error.response?.statusCode);

      case DioExceptionType.badCertificate:
        return const ConnectionException(
          message: 'Certificate verification failed',
        );

      case DioExceptionType.unknown:
        return UnknownException(
          message: error.message ?? 'An unknown error occurred',
        );
    }
  }

  static NetworkException _handleStatusCode(int? statusCode) {
    if (statusCode == null) {
      return const UnknownException();
    }

    switch (statusCode) {
      case 401:
        return const UnauthorizedException();
      case 403:
        return const ForbiddenException();
      case 404:
        return const NotFoundException();
      case >= 400 && < 500:
        return ClientException(statusCode: statusCode);
      case >= 500:
        return ServerException(statusCode: statusCode);
      default:
        return UnknownException(message: 'Status code: $statusCode');
    }
  }
}
