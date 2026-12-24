/// Raised by data sources when the remote API returns an unexpected response.
class ServerException implements Exception {
  const ServerException(this.message);

  final String message;

  @override
  String toString() => 'ServerException: $message';
}
