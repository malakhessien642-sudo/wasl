class AppUser {
  final String uid;
  final String name;
  final String email;
  AppUser(this.uid, this.name, this.email);
}

class Problem {
  final String id;
  final String title;
  final String details;
  final String category;
  final String area;
  final String authorId;
  final String authorName;
  final String status; // open | reviewing | solved
  final DateTime createdAt;
  final List<String> keywords;
  final String? acceptedSolutionId;
  Problem({
    required this.id,
    required this.title,
    required this.details,
    required this.category,
    required this.area,
    required this.authorId,
    required this.authorName,
    required this.status,
    required this.createdAt,
    required this.keywords,
    this.acceptedSolutionId,
  });
}

class Solution {
  final String id;
  final String text;
  final String authorId;
  final String authorName;
  final DateTime createdAt;
  Solution({
    required this.id,
    required this.text,
    required this.authorId,
    required this.authorName,
    required this.createdAt,
  });
}

class Notif {
  final String id;
  final String type; // solution | accepted | system
  final String text;
  final String problemId;
  final bool read;
  final DateTime createdAt;
  Notif({
    required this.id,
    required this.type,
    required this.text,
    required this.problemId,
    required this.read,
    required this.createdAt,
  });
}

class Cat {
  final String key;
  final String label;
  final int icon; // codepoint name map resolved in UI
  const Cat(this.key, this.label, this.icon);
}
