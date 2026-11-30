import 'package:equatable/equatable.dart';

class TokenPair extends Equatable {
  final String accessToken;
  final String refreshToken;

  const TokenPair({
    required this.accessToken,
    required this.refreshToken,
  });

  factory TokenPair.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
    final tokens = data['tokens'] is Map<String, dynamic>
        ? data['tokens'] as Map<String, dynamic>
        : data;

    final access =
        (tokens['access_token'] ?? tokens['accessToken'])?.toString().trim() ??
            '';
    final refresh =
        (tokens['refresh_token'] ?? tokens['refreshToken'])?.toString().trim() ??
            '';

    return TokenPair(
      accessToken: access,
      refreshToken: refresh,
    );
  }

  @override
  List<Object?> get props => [accessToken, refreshToken];
}
