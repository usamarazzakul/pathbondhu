import 'package:flutter_test/flutter_test.dart';
import 'package:pathbondhu/data/datasources/learning_local_reader.dart';
import 'package:pathbondhu/data/models/learning_dto.dart';
import 'package:pathbondhu/domain/entities/course.dart';
import 'package:pathbondhu/domain/entities/playback.dart';

CourseEntity _course(
  String id,
  String title, {
  int students = 0,
  double? rating,
  int price = 0,
  int day = 1,
}) => CourseEntity(
  id: id,
  title: title,
  description: '',
  category: 'Mobile',
  level: 'beginner',
  status: 'published',
  instructorId: 'i-1',
  instructorName: 'Tariq',
  lessonCount: 4,
  studentCount: students,
  isEnrolled: false,
  isBookmarked: false,
  price: price,
  ratingAverage: rating,
  ratingCount: 1,
  rev: 1,
  createdAt: DateTime.utc(2026, 12, day),
  updatedAt: DateTime.utc(2026, 12, day),
);

void main() {
  final sample = <CourseEntity>[
    _course('c3', 'Zebra Course', students: 50, rating: 4.9, price: 500, day: 10),
    _course('c1', 'Alpha Course', students: 10, rating: 4.2, price: 0, day: 20),
    _course('c2', 'Middle Course', students: 30, rating: null, price: 200, day: 15),
  ];

  test('sortCourses orders deterministically for every CatalogSort mode', () {
    expect(
      sortCourses(sample, CatalogSort.popular).map((c) => c.id),
      <String>['c3', 'c2', 'c1'],
    );
    expect(
      sortCourses(sample, CatalogSort.highestRated).map((c) => c.id),
      <String>['c3', 'c1', 'c2'],
    );
    expect(
      sortCourses(sample, CatalogSort.newest).map((c) => c.id),
      <String>['c1', 'c2', 'c3'],
    );
    expect(
      sortCourses(sample, CatalogSort.titleAZ).map((c) => c.id),
      <String>['c1', 'c2', 'c3'],
    );
    expect(
      sortCourses(sample, CatalogSort.priceLowHigh).map((c) => c.id),
      <String>['c1', 'c2', 'c3'],
    );
  });

  test('parses LessonPlayback and prefers HLS url when available', () {
    final playback = LearningDto.parsePlayback(<String, dynamic>{
      'lessonId': 'l-1',
      'kind': 'video',
      'mimeType': 'video/mp4',
      'sizeBytes': 1024,
      'durationSeconds': 120,
      'url': '/api/v1/media/m1/stream',
      'hlsUrl': '/api/v1/media/m1/hls/master.m3u8',
      'urlExpiresAt': '2026-12-29T12:00:00Z',
      'resumeAtSeconds': 42,
    });
    expect(playback.preferredStreamUrl, '/api/v1/media/m1/hls/master.m3u8');
    expect(playback.resumeAtSeconds, 42);
  });
}
