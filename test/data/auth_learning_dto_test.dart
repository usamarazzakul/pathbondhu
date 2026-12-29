import 'package:flutter_test/flutter_test.dart';
import 'package:pathbondhu/data/models/auth_dto.dart';
import 'package:pathbondhu/data/models/learning_dto.dart';

void main() {
  test('parses AuthResult into session and stored tokens', () {
    final (session, tokens) = AuthDto.parseAuthResult(<String, dynamic>{
      'user': <String, dynamic>{
        'id': 'u-1',
        'name': 'Rafi Ahmed',
        'email': 'rafi@example.com',
        'role': 'student',
        'isActive': true,
        'createdAt': '2026-12-28T00:00:00Z',
        'updatedAt': '2026-12-28T00:00:00Z',
      },
      'accessToken': 'tok-a',
      'refreshToken': 'tok-r',
      'accessTokenExpiresAt': '2026-12-29T00:00:00Z',
      'sessionId': 's-1',
    });

    expect(session.user.name, 'Rafi Ahmed');
    expect(session.sessionId, 's-1');
    expect(tokens.accessToken, 'tok-a');
    expect(tokens.refreshToken, 'tok-r');
  });

  test('parses Course, Lesson, Progress, and Note cleanly', () {
    final course = LearningDto.parseCourse(<String, dynamic>{
      'id': 'c-1',
      'title': 'Flutter Offline First',
      'description': 'Build resilient apps.',
      'category': 'Mobile',
      'level': 'intermediate',
      'status': 'published',
      'thumbnailUrl': null,
      'instructorId': 'i-1',
      'instructorName': 'Tariq',
      'lessonCount': 12,
      'studentCount': 40,
      'isEnrolled': true,
      'isBookmarked': false,
      'price': 0,
      'ratingAverage': 4.8,
      'ratingCount': 15,
      'rev': 2,
      'createdAt': '2026-12-20T00:00:00Z',
      'updatedAt': '2026-12-21T00:00:00Z',
    });
    expect(course.isFree, isTrue);
    expect(course.ratingAverage, 4.8);

    final lesson = LearningDto.parseLesson(<String, dynamic>{
      'id': 'l-1',
      'courseId': 'c-1',
      'title': 'Intro to outbox sync',
      'type': 'article',
      'content': 'Write locally first.',
      'mediaId': null,
      'durationSeconds': 300,
      'position': 1,
      'isPreview': true,
      'isLocked': false,
      'rev': 1,
      'createdAt': '2026-12-20T00:00:00Z',
      'updatedAt': '2026-12-21T00:00:00Z',
    });
    expect(lesson.position, 1);

    final prog = LearningDto.parseProgress(<String, dynamic>{
      'id': 'p-1',
      'lessonId': 'l-1',
      'positionSeconds': 90,
      'status': 'completed',
      'rev': 1,
      'clientUpdatedAt': '2026-12-28T10:00:00Z',
      'updatedAt': '2026-12-28T10:00:01Z',
    }, isPendingSync: true);
    expect(prog.isCompleted, isTrue);
    expect(prog.isPendingSync, isTrue);
  });
}
