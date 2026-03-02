import 'package:dio/dio.dart';

class HttpClient {
  static final HttpClient _instance = HttpClient._internal();
  factory HttpClient() => _instance;

  late final Dio dio;

  HttpClient._internal() {
    dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {
        'User-Agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
                '(KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
      },
    ));
  }

  Future<Response> get(
    String url, {
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    ResponseType? responseType,
  }) async {
    // 合并默认 headers 和传入的 headers，传入的 headers 优先级更高
    final finalHeaders = <String, String>{};
    finalHeaders
        .addAll(dio.options.headers.map((k, v) => MapEntry(k, v.toString())));
    if (headers != null) {
      finalHeaders.addAll(headers);
    }

    return dio.get(
      url,
      queryParameters: queryParameters,
      options: Options(
        headers: finalHeaders,
        responseType: responseType,
      ),
    );
  }
}
