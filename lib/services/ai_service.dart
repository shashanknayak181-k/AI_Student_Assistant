

class AiService {
  Future<String> sendMessage(
    String message, {
    List<Map<String, String>>? context,
  }) async {
    return "Hey";
  }
}

/// Describes an AI request failure that can be shown to the student.
class AiException implements Exception {
  const AiException(this.message);

  final String message;

  @override
  String toString() => message;
}