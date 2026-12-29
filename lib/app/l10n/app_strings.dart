import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Supported UI languages for PathBondhu (persisted across restarts & logout).
enum AppLocale { en, bn }

/// Central EN/BN string table keeping all static UI copy local and zero-codegen.
final class AppStrings {
  const AppStrings(this.locale);

  final AppLocale locale;

  bool get isBn => locale == AppLocale.bn;

  // Navigation
  String get navHome => isBn ? 'হোম' : 'Home';
  String get navCourses => isBn ? 'কোর্স' : 'Courses';
  String get navExplore => isBn ? 'খুঁজুন' : 'Explore';
  String get navProfile => isBn ? 'প্রোফাইল' : 'Profile';

  // Common
  String get seeAll => isBn ? 'সব দেখুন' : 'See all';
  String get retry => isBn ? 'আবার চেষ্টা করুন' : 'Retry';
  String get cancel => isBn ? 'বাতিল' : 'Cancel';
  String get undo => isBn ? 'ফিরিয়ে আনুন' : 'Undo';
  String get free => isBn ? 'ফ্রি' : 'Free';
  String get done => isBn ? 'সম্পন্ন' : 'Done';
  String get save => isBn ? 'সেভ করুন' : 'Save';
  String get saved => isBn ? 'সেভ করা' : 'Saved';
  String get offlineBanner => isBn
      ? 'অফলাইন। সেভ করা লেসন দেখানো হচ্ছে; নেট ফিরলে অটো সিঙ্ক হবে।'
      : 'Offline. Showing saved lessons; changes sync when back online.';

  String lessonCount(int count) {
    if (isBn) return '$countটি লেসন';
    return count == 1 ? '1 lesson' : '$count lessons';
  }

  String courseCount(int count) {
    if (isBn) return '$countটি কোর্স';
    return count == 1 ? '1 course' : '$count courses';
  }

  // Auth
  String get appTagline => isBn
      ? 'নেট চলে গেলেও পড়াশোনা চলবে।'
      : 'Keep learning, even when your connection drops.';
  String get signIn => isBn ? 'সাইন ইন' : 'Sign in';
  String get createAccount => isBn ? 'অ্যাকাউন্ট খুলুন' : 'Create account';
  String get fullName => isBn ? 'পুরো নাম' : 'Full name';
  String get email => isBn ? 'ইমেইল' : 'Email';
  String get password => isBn ? 'পাসওয়ার্ড' : 'Password';
  String get forgotPassword => isBn ? 'পাসওয়ার্ড ভুলে গেছেন?' : 'Forgot password?';
  String get authFooter => isBn
      ? 'অফলাইন-ফার্স্ট পড়াশোনার সঙ্গী। প্রোগ্রেস লোকালে সেভ থাকে।'
      : 'Offline-first study companion. Progress saves locally.';

  // Home
  String get readyToStart => isBn ? 'শুরু করতে প্রস্তুত' : 'Ready to start';
  String get pickFirstCourse =>
      isBn ? 'আপনার প্রথম কোর্স বেছে নিন' : 'Pick your first course';
  String get pickFirstSubtitle => isBn
      ? 'যেকোনো কোর্সে এনরোল করে অফলাইনেও পড়াশোনা করুন।'
      : 'Enroll in any topic below to save lessons and study offline.';
  String get exploreCatalog => isBn ? 'কোর্স দেখুন' : 'Explore catalog';
  String get reviewCourse => isBn ? 'আবার দেখুন' : 'Review course';
  String get resumeLesson => isBn ? 'লেসন চালু করুন' : 'Resume lesson';
  String resumeAt(String mmss) => isBn ? '$mmss থেকে চালু' : 'Resume at $mmss';
  String upNext(String title) => isBn ? 'পরবর্তী: $title' : 'Up next: $title';
  String completedOfTotal(int done, int total) => isBn
      ? '$totalটির মধ্যে $doneটি লেসন সম্পন্ন'
      : '$done of $total lessons completed';
  String get enrolled => isBn ? 'এনরোল করা' : 'Enrolled';
  String get completed => isBn ? 'সম্পন্ন' : 'Completed';
  String get inProgress => isBn ? 'চলমান' : 'In progress';
  String get bookmarks => isBn ? 'বুকমার্ক' : 'Bookmarks';
  String get studyNotes => isBn ? 'স্টাডি নোট' : 'Study notes';
  String get yourCourses => isBn ? 'আপনার কোর্সসমূহ' : 'Your courses';
  String get featuredCourses => isBn ? 'ফিচার্ড কোর্স' : 'Featured courses';
  String get popularCourses => isBn ? 'জনপ্রিয় কোর্স' : 'Popular courses';
  String get catalogOfflineTitle =>
      isBn ? 'ক্যাটালগ অফলাইনে নেই' : 'Catalog unavailable offline';
  String get catalogOfflineMsg => isBn
      ? 'কোর্সগুলো লোড করতে কিছুক্ষণ অনলাইনে এসে চেষ্টা করুন।'
      : 'Reconnect briefly to load available courses.';

  // My Courses
  String get myCoursesTitle => isBn ? 'আমার কোর্স' : 'My courses';
  String get myCoursesSubtitle => isBn ? 'অফলাইনেও উপলব্ধ' : 'Available offline';
  String get overallProgress => isBn ? 'মোট অগ্রগতি' : 'Overall progress';
  String get filterAll => isBn ? 'সব' : 'All';
  String get filterSaved => isBn ? 'সেভ করা' : 'Saved';
  String get nothingEnrolledYet =>
      isBn ? 'এখনো এনরোল করা হয়নি' : 'Nothing enrolled yet';
  String get tapCourseToPreview => isBn
      ? 'প্রিভিউ বা এনরোল করতে নিচের যেকোনো কোর্সে ট্যাপ করুন।'
      : 'Tap a course below to preview or enroll.';
  String activeSummary(int finished, int active) => isBn
      ? '$finishedটি শেষ, $activeটি চলমান'
      : '$finished finished, $active active';

  // Explore
  String get exploreTitle => isBn ? 'খুঁজুন' : 'Explore';
  String get exploreSubtitle =>
      isBn ? 'পড়ার জন্য কোর্স খুঁজুন' : 'Find courses to study';
  String get searchCoursesHint =>
      isBn ? 'কোর্স বা বিষয় খুঁজুন' : 'Search courses or topics';
  String get clearFilters => isBn ? 'ফিল্টার মুছুন' : 'Clear filters';

  // Course Detail
  String get courseOverview => isBn ? 'কোর্স পরিচিতি' : 'Course overview';
  String get aboutCourse => isBn ? 'কোর্স সম্পর্কে' : 'About this course';
  String get syllabus => isBn ? 'সিলেবাস' : 'Syllabus';
  String get discussion => isBn ? 'আলোচনা' : 'Discussion';
  String get reviews => isBn ? 'রিভিউ' : 'Reviews';
  String get enrollFree =>
      isBn ? 'ফ্রিতে এনরোল করুন (অনলাইন)' : 'Enroll free (online)';
  String get startCourse => isBn ? 'কোর্স শুরু করুন' : 'Start course';

  // Lesson Viewer
  String get lessonReading => isBn ? 'লেসন পড়া' : 'Lesson reading';
  String get markComplete => isBn ? 'সম্পন্ন চিহ্নিত করুন' : 'Mark complete';
  String get completedUndo =>
      isBn ? 'সম্পন্ন · বাতিল করতে ট্যাপ করুন' : 'Completed · tap to undo';
  String get previous => isBn ? 'আগেরটি' : 'Previous';
  String get nextLesson => isBn ? 'পরবর্তী লেসন' : 'Next lesson';
  String get nextLocked => isBn ? 'পরবর্তী (লক করা)' : 'Next (locked)';
  String get saveNote => isBn ? 'নোট সেভ করুন' : 'Save note';
  String get savedOffline => isBn ? 'অফলাইনে সেভ থাকে' : 'Saved offline';
  String get writeNoteHint => isBn
      ? 'একটি স্টাডি নোট বা গুরুত্বপূর্ণ পয়েন্ট লিখুন…'
      : 'Write a study note or key takeaway…';
  String get enrollToTrack =>
      isBn ? 'প্রোগ্রেস ট্র্যাক করতে এনরোল করুন' : 'Enroll to track progress';

  // Bookmarks, History & Notes
  String get coursesTab => isBn ? 'কোর্স' : 'Courses';
  String get videosTab => isBn ? 'ভিডিও' : 'Videos';
  String get historyTitle => isBn ? 'হিস্ট্রি' : 'History';
  String get today => isBn ? 'আজ' : 'Today';
  String get yesterday => isBn ? 'গতকাল' : 'Yesterday';
  String get earlier => isBn ? 'আগে' : 'Earlier';
  String get notesTitle => isBn ? 'নোটস' : 'Notes';
  String get searchNotesHint =>
      isBn ? 'নোট বা লেসনের নাম খুঁজুন' : 'Search notes or lesson titles';

  // Profile
  String get profileTitle => isBn ? 'প্রোফাইল' : 'Profile';
  String get profileSubtitle =>
      isBn ? 'অ্যাকাউন্ট, থিম ও ভাষা' : 'Account, theme & language';
  String get appearanceTitle =>
      isBn ? 'থিম, ভাষা ও ফিডব্যাক' : 'Appearance & feedback';
  String get languageLabel => isBn ? 'ভাষা' : 'Language';
  String get themeLight => isBn ? 'লাইট' : 'Light';
  String get themeDark => isBn ? 'ডার্ক' : 'Dark';
  String get themeSystem => isBn ? 'সিস্টেম' : 'System';
  String get hapticFeedback => isBn ? 'হ্যাপটিক ফিডব্যাক' : 'Haptic feedback';
  String get hapticSubtitle => isBn
      ? 'ট্যাপ ও সিঙ্কে হালকা কম্পন'
      : 'Subtle tactile cues on taps and sync';
  String get learningLibrary => isBn ? 'লার্নিং লাইব্রেরি' : 'Learning library';
  String get savedBookmarks => isBn ? 'সেভ করা বুকমার্ক' : 'Saved bookmarks';
  String get savedBookmarksSub =>
      isBn ? 'কোর্স ও ভিডিও টাইমস্ট্যাম্প' : 'Courses and video timestamps';
  String get allStudyNotes => isBn ? 'সব স্টাডি নোট' : 'All study notes';
  String get allStudyNotesSub => isBn
      ? 'লেসনে লেখা নোট খুঁজুন'
      : 'Search notes written across lessons';
  String get notifications => isBn ? 'নোটিফিকেশন' : 'Notifications';
  String get notificationsSub =>
      isBn ? 'কোর্স আপডেট ও রিমাইন্ডার' : 'Course updates and reminders';
  String get accountDevices => isBn ? 'অ্যাকাউন্ট ও ডিভাইস' : 'Account & devices';
  String get accountDevicesSub => isBn
      ? 'প্রোফাইল, পাসওয়ার্ড ও সক্রিয় সেশন'
      : 'Profile, password & active sessions';
  String get offlineSync => isBn ? 'অফলাইন সিঙ্ক' : 'Offline sync';
  String get syncNow => isBn ? 'এখনই সিঙ্ক করুন' : 'Sync now';
  String get openDiagnostics =>
      isBn ? 'সিঙ্ক ডায়াগনস্টিকস খুলুন' : 'Open sync diagnostics';
  String get signOut => isBn ? 'সাইন আউট' : 'Sign out';
}

/// Provides localized strings matching the active [AppLocale].
final Provider<AppLocale> initialLocaleProvider = Provider<AppLocale>(
  (ref) => AppLocale.en,
);

class LocaleNotifier extends Notifier<AppLocale> {
  @override
  AppLocale build() => ref.watch(initialLocaleProvider);

  void setLocale(AppLocale locale) {
    state = locale;
  }
}

final NotifierProvider<LocaleNotifier, AppLocale> localeProvider =
    NotifierProvider<LocaleNotifier, AppLocale>(LocaleNotifier.new);

final Provider<AppStrings> stringsProvider = Provider<AppStrings>(
  (ref) => AppStrings(ref.watch(localeProvider)),
);
