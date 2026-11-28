class Failure {
  final String code;
  final String message;
  final String action;
  final bool isRetryAvailable;

  const Failure({
    required this.code,
    required this.message,
    required this.action,
    this.isRetryAvailable = false,
  });

  Failure copyWith({
    String? code,
    String? message,
    String? action,
    bool? isRetryAvailable,
  }) {
    return Failure(
      code: code ?? this.code,
      message: message ?? this.message,
      action: action ?? this.action,
      isRetryAvailable: isRetryAvailable ?? this.isRetryAvailable,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Failure &&
        other.code == code &&
        other.message == message &&
        other.action == action &&
        other.isRetryAvailable == isRetryAvailable;
  }

  @override
  int get hashCode => Object.hash(code, message, action, isRetryAvailable);

  @override
  String toString() => 'Failure[$code]: $message';
}
