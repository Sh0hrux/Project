import 'package:dio/dio.dart';
import 'package:startup_app/core/error/exceptions.dart';
import 'package:startup_app/core/error/failures.dart';

class ErrorHandler {
  ErrorHandler._();

  static const Map<String, String> _apiErrorMessages = {
    'unauthorized': "Sessiya tugagan yoki ruxsat yo'q. Qayta kiring",
    'invalidCredentials': "Email yoki parol noto'g'ri",
    'invalidToken': "Token yaroqsiz yoki muddati o'tgan",
    'tokenReused': "Xavfsizlik sababli sessiya yopildi. Qayta kiring",
    'blocked': 'Hisobingiz bloklangan',
    'forbidden': "Bu amal uchun ruxsatingiz yo'q",
    'noOrganization': "Siz hech bir tashkilotga biriktirilmagansiz",
    'notFound': "So'ralgan ma'lumot topilmadi",
    'emailTaken': 'Bu email allaqachon band',
    'rate_limited': "Juda ko'p urinish. Birozdan keyin qayta urining",
    'invalidTransition': "Vazifa holatini bunday o'zgartirib bo'lmaydi",
    'noteRequired': 'Izoh kamida 3 ta belgidan iborat bo\'lishi kerak',
    'wrongPassword': "Joriy parol noto'g'ri",
    'passwordWeak':
        "Parol kamida 8 belgi, katta/kichik harf va raqamdan iborat bo'lishi kerak",
    'passwordMismatch': 'Parollar bir-biriga mos kelmadi',
    'empty': "Yangilash uchun ma'lumot kiritilmadi",
  };

  static String extractErrorMessage(dynamic data, {int? statusCode}) {
    if (data is Map) {
      if (data['message'] != null && data['message'].toString().trim().isNotEmpty) {
        return data['message'].toString();
      }
      final detail = data['detail'];
      if (detail is String && detail.trim().isNotEmpty) {
        final code = detail.trim();
        return _apiErrorMessages[code] ?? code;
      }
      if (detail is List && detail.isNotEmpty) {
        final first = detail.first;
        if (first is Map && first['msg'] != null) {
          final msg = first['msg'].toString();
          for (final entry in _apiErrorMessages.entries) {
            if (msg.contains(entry.key)) {
              return entry.value;
            }
          }
          return msg;
        }
      }
    }

    if (statusCode != null && statusCode >= 500 && statusCode < 600) {
      return "Serverda vaqtinchalik xatolik yuz berdi. Birozdan keyin qayta urining";
    }
    if (statusCode == 401) {
      return "Avtorizatsiyadan o'tilmagan";
    }
    if (statusCode == 403) {
      return "Ruxsat berilmadi";
    }
    if (statusCode == 404) {
      return "Ma'lumot topilmadi";
    }
    if (statusCode == 429) {
      return "Juda ko'p so'rov yuborildi. Biroz kutib qayta urining";
    }
    return "Serverda xatolik yuz berdi";
  }

  static Failure handleDioError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return const NetworkFailure(
          message: "Serverga ulanishda vaqt tugadi yoki internet yo'q",
        );
      case DioExceptionType.badResponse:
        final statusCode = error.response?.statusCode;
        final data = error.response?.data;
        final message = extractErrorMessage(data, statusCode: statusCode);

        if (statusCode == 401) {
          return UnauthorizedFailure(
            message: message.isNotEmpty ? message : "Avtorizatsiyadan o'tilmagan",
            statusCode: 401,
          );
        }

        if (statusCode == 403) {
          return ForbiddenFailure(
            message: message,
            statusCode: 403,
          );
        }

        if (statusCode == 404) {
          return NotFoundFailure(
            message: message,
            statusCode: 404,
          );
        }

        return ServerFailure(
          message: message,
          statusCode: statusCode,
        );
      case DioExceptionType.cancel:
        return const ServerFailure(message: "So'rov bekor qilindi");
      default:
        if (error.error is FormatException) {
          return const ServerFailure(
            message: "Server javobi noto'g'ri formatda",
          );
        }
        final errorText = '${error.error ?? ''} ${error.message ?? ''}';
        if (errorText.contains('SocketException') ||
            errorText.contains('Failed host lookup')) {
          return const NetworkFailure(
            message: "Serverga ulanishda vaqt tugadi yoki internet yo'q",
          );
        }
        return UnknownFailure(
          message: error.message ?? "Kutilmagan tarmoq xatosi",
        );
    }
  }

  static Failure handleException(Object exception) {
    if (exception is DioException) {
      return handleDioError(exception);
    }
    if (exception is UnauthorizedException) {
      return UnauthorizedFailure(message: exception.message);
    }
    if (exception is InvalidTokenException) {
      return InvalidTokenFailure(message: exception.message);
    }
    if (exception is NetworkException) {
      return NetworkFailure(message: exception.message);
    }
    if (exception is ServerException) {
      if (exception.statusCode == 403) {
        return ForbiddenFailure(
          message: exception.message,
          statusCode: 403,
        );
      }
      if (exception.statusCode == 404) {
        return NotFoundFailure(
          message: exception.message,
          statusCode: 404,
        );
      }
      return ServerFailure(
        message: exception.message,
        statusCode: exception.statusCode,
      );
    }
    if (exception is CacheException) {
      return CacheFailure(message: exception.message);
    }
    if (exception is FormatException) {
      return const ServerFailure(message: "Server javobi noto'g'ri formatda");
    }
    if (exception is Failure) {
      return exception;
    }
    return UnknownFailure(message: exception.toString());
  }
}
