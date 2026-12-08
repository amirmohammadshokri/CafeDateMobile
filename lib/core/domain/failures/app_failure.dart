enum FailureKind {
  validation,
  unauthenticated,
  forbidden,
  conflict,
  unavailable,
  network,
  unknown,
}

class AppFailure {
  const AppFailure(this.kind, this.message, {this.fields = const {}});
  final FailureKind kind;
  final String message;
  final Map<String, List<String>> fields;
}
