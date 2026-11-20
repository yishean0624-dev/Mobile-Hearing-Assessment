/// Only deliberately written messages may cross into the user interface.
class UserMessage implements Exception {
  const UserMessage(this.message);
  final String message;
}

String errorMessage(Object error, {required String fallback}) =>
    error is UserMessage ? error.message : fallback;
