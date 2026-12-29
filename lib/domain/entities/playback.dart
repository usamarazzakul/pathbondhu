/// Sort modes for the Explore course catalog (always deterministic via id tie-break).
enum CatalogSort {
  popular('Most popular'),
  highestRated('Top rated'),
  newest('Newest'),
  titleAZ('Title A–Z'),
  priceLowHigh('Price: low–high');

  const CatalogSort(this.label);
  final String label;
}

/// Pure Dart playback descriptor mirroring the LMS API `Playback` schema.
final class LessonPlayback {
  const LessonPlayback({
    required this.lessonId,
    required this.kind,
    required this.mimeType,
    required this.sizeBytes,
    required this.url,
    required this.urlExpiresAt,
    required this.resumeAtSeconds,
    this.durationSeconds,
    this.hlsUrl,
  });

  final String lessonId;
  final String kind;
  final String mimeType;
  final int sizeBytes;
  final int? durationSeconds;
  final String url;
  final String? hlsUrl;
  final DateTime urlExpiresAt;
  final int resumeAtSeconds;

  /// Prefers adaptive HLS URL on unstable connections when available.
  String get preferredStreamUrl =>
      (hlsUrl != null && hlsUrl!.trim().isNotEmpty) ? hlsUrl!.trim() : url.trim();
}
