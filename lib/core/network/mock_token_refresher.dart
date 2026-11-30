import 'package:startup_app/core/network/token_refresher.dart';
import 'package:startup_app/features/auth/data/datasources/mock_jwt_helper.dart';

class MockTokenRefresher implements TokenRefresher {
  @override
  Future<TokenRefreshResult?> refresh(String refreshToken) async {
    if (refreshToken == 'invalid_refresh_token') {
      return null;
    }
    return TokenRefreshResult(
      accessToken: MockJwtHelper.createToken(),
    );
  }
}
