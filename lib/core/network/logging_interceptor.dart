import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:startup_app/core/utils/sensitive_data_masker.dart';

class LoggingInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (kDebugMode) {
      final maskedHeaders = SensitiveDataMasker.maskMap(options.headers);
      final maskedQuery = options.queryParameters.isNotEmpty
          ? SensitiveDataMasker.maskMap(options.queryParameters)
          : null;
      final maskedData = SensitiveDataMasker.maskValue(options.data);
      debugPrint(
        '[DIO Request] ${options.method} ${SensitiveDataMasker.maskText(options.uri.toString())}',
      );
      debugPrint('[DIO Headers] $maskedHeaders');
      if (maskedQuery != null) {
        debugPrint('[DIO Query] $maskedQuery');
      }
      if (maskedData != null) {
        debugPrint('[DIO Body] $maskedData');
      }
    }
    super.onRequest(options, handler);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (kDebugMode) {
      debugPrint(
        '[DIO Response] ${response.statusCode} ${SensitiveDataMasker.maskText(response.requestOptions.uri.toString())}',
      );
      debugPrint(
        '[DIO Response Body] ${SensitiveDataMasker.maskValue(response.data)}',
      );
    }
    super.onResponse(response, handler);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (kDebugMode) {
      debugPrint(
        '[DIO Error] ${err.type} ${SensitiveDataMasker.maskText(err.requestOptions.uri.toString())}',
      );
      debugPrint(
        '[DIO Error Message] ${SensitiveDataMasker.maskText(err.message ?? '')}',
      );
    }
    super.onError(err, handler);
  }
}
