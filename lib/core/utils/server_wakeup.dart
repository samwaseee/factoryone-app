Future<bool> waitForServer(
  Future<bool> Function() check, {
  int maxAttempts = 6,
  Duration delay = const Duration(seconds: 8),
  Future<void> Function(Duration)? sleep,
}) async {
  final sleepFn = sleep ?? Future<void>.delayed;

  for (int attempt = 1; attempt <= maxAttempts; attempt++) {
    bool ok = false;
    try {
      ok = await check();
    } catch (_) {
      ok = false;
    }

    if (ok) {
      return true;
    }

    if (attempt < maxAttempts) {
      await sleepFn(delay);
    }
  }

  return false;
}
