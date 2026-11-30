import 'package:dio/dio.dart';

/// Sessiya davri (`epoch`) hisoblagichi va ketayotgan so'rovlarni bekor qiluvchi koordinator.
/// Logout va tashkilot almashtirishda `epoch` oshiriladi hamda faol `CancelToken` bekor qilinadi.
class SessionManager {
  int _epoch = 0;
  CancelToken _cancelToken = CancelToken();

  int get epoch => _epoch;

  CancelToken get currentCancelToken {
    if (_cancelToken.isCancelled) {
      _cancelToken = CancelToken();
    }
    return _cancelToken;
  }

  void bumpEpoch() {
    _epoch++;
  }

  void advanceEpoch([String reason = "Sessiya yoki tashkilot o'zgardi"]) {
    _epoch++;
    if (!_cancelToken.isCancelled) {
      _cancelToken.cancel(reason);
    }
    _cancelToken = CancelToken();
  }
}
