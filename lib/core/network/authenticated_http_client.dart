import 'package:http/http.dart';
import 'dart:async';

class AuthenticatedHttpClient extends BaseClient {
  final Client _inner;
  final Future<String?> Function() _getAccessToken;
  final Future<void> Function() _refreshTokens;
  final Future<void> Function() _onUnauthorized;

  AuthenticatedHttpClient({
    required Client inner,
    required Future<String?> Function() getAccessToken,
    required Future<void> Function() refreshTokens,
    required Future<void> Function() onUnauthorized,
  })  : _inner = inner,
        _getAccessToken = getAccessToken,
        _refreshTokens = refreshTokens,
        _onUnauthorized = onUnauthorized;

  @override
  Future<StreamedResponse> send(BaseRequest request) async {
    // Add Authorization header
    final token = await _getAccessToken();
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    // Send request
    var response = await _inner.send(request);

    // Handle 401 error
    if (response.statusCode == 401 && token != null) {
      // Drain the response body to allow retry
      await response.stream.drain();

      try {
        // Refresh token
        await _refreshTokens();

        // Clone request with new token and retry
        final newToken = await _getAccessToken();
        if (newToken != null && newToken.isNotEmpty) {
          final retryRequest = _cloneRequest(request);
          retryRequest.headers['Authorization'] = 'Bearer $newToken';
          response = await _inner.send(retryRequest);

          // Still 401 after retry, authentication failed
          if (response.statusCode == 401) {
            await _onUnauthorized();
          }
        }
      } catch (e) {
        // Refresh failed, logout
        await _onUnauthorized();
        rethrow;
      }
    }

    return response;
  }

  BaseRequest _cloneRequest(BaseRequest request) {
    BaseRequest newRequest;

    if (request is Request) {
      newRequest = Request(request.method, request.url)
        ..bodyBytes = request.bodyBytes;
    } else if (request is MultipartRequest) {
      newRequest = MultipartRequest(request.method, request.url)
        ..fields.addAll(request.fields)
        ..files.addAll(request.files);
    } else {
      throw UnsupportedError(
          'Request type ${request.runtimeType} cloning not supported');
    }

    newRequest.headers.addAll(request.headers);
    return newRequest;
  }

  @override
  void close() {
    _inner.close();
  }
}
