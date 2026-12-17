class Note {
  final String id;
  final String title;
  final String body;
  final DateTime updatedAt;

  const Note({
    required this.id,
    required this.title,
    required this.body,
    required this.updatedAt,
  });

  factory Note.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final title = json['title'];
    final body = json['body'];
    final updatedAt = json['updatedAt'];
    if (id is! String ||
        title is! String ||
        body is! String ||
        updatedAt is! String) {
      throw FormatException('Некоректний запис нотатки: $json');
    }
    return Note(
      id: id,
      title: title,
      body: body,
      updatedAt: DateTime.parse(updatedAt),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'updatedAt': updatedAt.toIso8601String(),
  };

  Note copyWith({String? title, String? body, DateTime? updatedAt}) => Note(
    id: id,
    title: title ?? this.title,
    body: body ?? this.body,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  @override
  bool operator ==(Object other) =>
      other is Note &&
      other.id == id &&
      other.title == title &&
      other.body == body &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(id, title, body, updatedAt);
}
