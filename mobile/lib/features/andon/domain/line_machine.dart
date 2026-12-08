/// A machine of a production line, as `/api/lines/{id}/machines` returns it.
class LineMachine {
  const LineMachine({
    required this.id,
    required this.factoryId,
    required this.lineId,
    required this.name,
    required this.code,
    required this.qrCode,
  });

  /// Throws [FormatException] if the JSON does not have the expected shape.
  factory LineMachine.fromJson(Object? json) {
    if (json case {
      'id': final String id,
      'factoryId': final String factoryId,
      'lineId': final String lineId,
      'name': final String name,
      'code': final String code,
      'qrCode': final String qrCode,
    }) {
      return LineMachine(
        id: id,
        factoryId: factoryId,
        lineId: lineId,
        name: name,
        code: code,
        qrCode: qrCode,
      );
    }
    throw const FormatException('Unexpected machine response.');
  }

  final String id;
  final String factoryId;
  final String lineId;
  final String name;

  /// Short code printed on the machine, e.g. "PR-01".
  final String code;

  /// The code on the machine's QR label.
  final String qrCode;

  /// For the search box: the name or the code contains the text, ignoring case.
  bool matches(String query) {
    final text = query.trim().toLowerCase();
    return text.isEmpty ||
        name.toLowerCase().contains(text) ||
        code.toLowerCase().contains(text);
  }
}
