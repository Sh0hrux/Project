import 'package:equatable/equatable.dart';

abstract class Failure extends Equatable {
  final String message;
  final int? statusCode;

  const Failure({required this.message, this.statusCode});

  @override
  List<Object?> get props => [message, statusCode];
}

class ServerFailure extends Failure {
  const ServerFailure({required super.message, super.statusCode});
}

class ForbiddenFailure extends ServerFailure {
  const ForbiddenFailure({
    super.message = "Bu amal uchun ruxsatingiz yo'q",
    super.statusCode = 403,
  });
}

class NotFoundFailure extends ServerFailure {
  const NotFoundFailure({
    super.message = "So'ralgan ma'lumot topilmadi",
    super.statusCode = 404,
  });
}

class NetworkFailure extends Failure {
  const NetworkFailure({
    super.message = "Internet bilan aloqa mavjud emas",
    super.statusCode,
  });
}

class CacheFailure extends Failure {
  const CacheFailure({
    super.message = "Keshdan ma'lumot olishda xatolik yuz berdi",
    super.statusCode,
  });
}

class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure({
    super.message = "Avtorizatsiyadan o'tilmagan",
    super.statusCode = 401,
  });
}

class InvalidTokenFailure extends Failure {
  const InvalidTokenFailure({
    super.message = "Token yaroqsiz yoki muddati o'tgan",
    super.statusCode = 401,
  });
}

class UnknownFailure extends Failure {
  const UnknownFailure({
    super.message = "Kutilmagan xatolik yuz berdi",
    super.statusCode,
  });
}
