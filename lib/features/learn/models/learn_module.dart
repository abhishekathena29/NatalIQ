/// A labelled block within a lesson besides the main body — e.g. "Example: a
/// flexible protein day" or "Try this now: the 60-second reset" — rendered as
/// its own callout with a bullet list.
class LearnExtra {
  final String heading;
  final List<String> items;

  const LearnExtra({required this.heading, required this.items});

  factory LearnExtra.fromJson(Map<String, dynamic> json) => LearnExtra(
        heading: json['heading'] as String,
        items: (json['items'] as List).cast<String>(),
      );
}

/// One "Sources reviewed" citation, in the standard form
/// `Publisher. “Title.” What it was used for.`, plus a link to the original
/// when there is one.
class LearnSource {
  final String text;
  final String? url;

  const LearnSource({required this.text, this.url});

  factory LearnSource.fromJson(Object json) => json is String
      ? LearnSource(text: json)
      : LearnSource(
          text: (json as Map<String, dynamic>)['text'] as String,
          url: json['url'] as String?,
        );
}

class LearnLesson {
  final String id;
  final int number;
  final String title;
  final List<String> body;
  final List<String> keyPoints;
  final List<LearnSource> sources;
  final List<LearnExtra> extras;

  /// Other lessons worth reading next, as `moduleId/lessonId` paths.
  final List<String> related;

  /// Show the "reduced, stopped or changed movements — call now" card.
  final bool movementCard;

  const LearnLesson({
    required this.id,
    required this.number,
    required this.title,
    required this.body,
    required this.keyPoints,
    required this.sources,
    required this.extras,
    this.related = const [],
    this.movementCard = false,
  });

  factory LearnLesson.fromJson(Map<String, dynamic> json) => LearnLesson(
        id: json['id'] as String,
        number: json['number'] as int,
        title: json['title'] as String,
        body: (json['body'] as List).cast<String>(),
        keyPoints: (json['keyPoints'] as List).cast<String>(),
        sources: (json['sources'] as List).map((e) => LearnSource.fromJson(e as Object)).toList(),
        extras: (json['extras'] as List)
            .map((e) => LearnExtra.fromJson(e as Map<String, dynamic>))
            .toList(),
        related: (json['related'] as List?)?.cast<String>() ?? const [],
        movementCard: json['movementCard'] as bool? ?? false,
      );
}

class LearnModule {
  final String id;
  final String title;
  final List<LearnLesson> lessons;

  /// Shown at the foot of every lesson in the module, e.g. the Baby
  /// Development safety footer.
  final String? safetyNote;

  const LearnModule({required this.id, required this.title, required this.lessons, this.safetyNote});

  factory LearnModule.fromJson(Map<String, dynamic> json) => LearnModule(
        id: json['id'] as String,
        title: json['title'] as String,
        lessons: (json['lessons'] as List)
            .map((e) => LearnLesson.fromJson(e as Map<String, dynamic>))
            .toList(),
        safetyNote: json['safetyNote'] as String?,
      );
}
