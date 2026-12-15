class ApiException implements Exception {
  const ApiException(this.message, [this.statusCode = 0, this.retryAfter]);
  final String message;
  final int statusCode;
  final int? retryAfter;
  @override
  String toString() => message;
}
