import 'dart:convert';
import 'dart:math';

import 'local_auth.dart';
import 'local_store.dart';

class DestinationComment {
  const DestinationComment({
    required this.id,
    required this.authorEmail,
    required this.authorName,
    required this.text,
    required this.createdAt,
  });

  final String id;
  final String authorEmail;
  final String authorName;
  final String text;
  final DateTime createdAt;

  factory DestinationComment.fromJson(Map<String, dynamic> json) =>
      DestinationComment(
        id: json['id'] as String,
        authorEmail: json['authorEmail'] as String,
        authorName: json['authorName'] as String,
        text: json['text'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );

  Map<String, Object?> toJson() => {
    'id': id,
    'authorEmail': authorEmail,
    'authorName': authorName,
    'text': text,
    'createdAt': createdAt.toUtc().toIso8601String(),
  };
}

class CommentException implements Exception {
  const CommentException(this.message);
  final String message;
}

/// Comments are shared by demo accounts on this device, per destination.
class DestinationComments {
  DestinationComments(this.store);
  final LocalStore store;

  String _key(String destinationId) => 'jelajah.comments.v1.$destinationId';

  Future<List<DestinationComment>> load(String destinationId) async {
    final value = await store.read(_key(destinationId));
    if (value == null) return [];
    final comments = (jsonDecode(value) as List)
        .map(
          (item) => DestinationComment.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
    comments.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return comments;
  }

  Future<List<DestinationComment>> add(
    String destinationId,
    LocalUser user,
    String text,
  ) async {
    text = text.trim();
    if (text.isEmpty || text.length > 500) {
      throw const CommentException('Tulis komentar antara 1–500 karakter.');
    }
    final comments = await load(destinationId);
    final random = Random.secure();
    final comment = DestinationComment(
      id: base64UrlEncode(List<int>.generate(18, (_) => random.nextInt(256))),
      authorEmail: user.email,
      authorName: user.name,
      text: text,
      createdAt: DateTime.now().toUtc(),
    );
    final updated = [comment, ...comments];
    await _save(destinationId, updated);
    return updated;
  }

  Future<List<DestinationComment>> delete(
    String destinationId,
    LocalUser user,
    String commentId,
  ) async {
    final comments = await load(destinationId);
    final matching = comments.where((item) => item.id == commentId);
    if (matching.isEmpty || matching.first.authorEmail != user.email) {
      throw const CommentException(
        'Kamu hanya dapat menghapus komentar sendiri.',
      );
    }
    final updated = comments.where((item) => item.id != commentId).toList();
    await _save(destinationId, updated);
    return updated;
  }

  Future<void> _save(String destinationId, List<DestinationComment> comments) =>
      store.write(
        _key(destinationId),
        jsonEncode(comments.map((item) => item.toJson()).toList()),
      );
}
