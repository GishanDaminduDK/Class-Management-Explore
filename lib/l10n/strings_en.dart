// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'strings.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class StringsEn extends Strings {
  StringsEn([String locale = 'en']) : super(locale);

  @override
  String get classes => 'Classes';

  @override
  String get newClass => 'Create class';

  @override
  String get editClass => 'Edit class';

  @override
  String get className => 'Class name';

  @override
  String get weekday => 'Weekly lesson';

  @override
  String get first => 'First class date';

  @override
  String get archive => 'Archive class';

  @override
  String get archived => 'Archived classes';

  @override
  String get archiveInfo =>
      'Records will remain available to read and export. Restore to make changes.';

  @override
  String get activate => 'Restore class';

  @override
  String get scheduleInfo =>
      'This will regenerate the weekly dates starting on';

  @override
  String get locked => 'Schedule locked by marks or lesson changes.';

  @override
  String get next => 'Next lesson';

  @override
  String get searchClasses => 'Search classes';

  @override
  String get search => 'Name or phone';

  @override
  String get monthView => 'Month';

  @override
  String get week => 'Mark week';

  @override
  String get students => 'Students';

  @override
  String get student => 'Student';

  @override
  String get add => 'Add student';

  @override
  String get edit => 'Edit student';

  @override
  String get fullName => 'Full name';

  @override
  String get tel => 'Telephone number';

  @override
  String get join => 'Joined';

  @override
  String get left => 'Last enrolled day';

  @override
  String get remove => 'End enrollment';

  @override
  String get removeInfo =>
      'After this date the student leaves the active list. Earlier records stay available.';

  @override
  String get resume => 'Remove end date';

  @override
  String get past => 'Past students';

  @override
  String get active => 'Active students';

  @override
  String get siblings =>
      'This name and phone already exist in this class. Keep separate entries?';

  @override
  String get name => 'Enter a name.';

  @override
  String get phone => 'Enter 7–15 digits with an optional leading +.';

  @override
  String get duplicate =>
      'An active class already has this name. Choose another name.';

  @override
  String get dateError => 'Check the date and its order.';

  @override
  String get orphan =>
      'This change would leave marks or fees outside enrollment or move marks into the future.';

  @override
  String get occupied =>
      'Choose a date without another lesson or reserved slot.';

  @override
  String get clearFirst => 'Clear all marks before skipping this lesson.';

  @override
  String get future =>
      'This class has not happened yet, so it cannot be marked.';

  @override
  String get changed => 'Records changed. Check the latest values.';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirm => 'Confirm';

  @override
  String get close => 'Close';

  @override
  String get undo => 'Undo';

  @override
  String get saved => 'Saved';

  @override
  String get error =>
      'Could not complete the action. Check storage and try again.';

  @override
  String get retry => 'Retry';

  @override
  String get today => 'Today';

  @override
  String get previous => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String get all => 'Everyone';

  @override
  String get unpaid => 'Unpaid';

  @override
  String get paid => 'Paid';

  @override
  String get fees => 'Monthly fees';

  @override
  String get noFee => 'Fee unmarked';

  @override
  String get missing => 'Missing weekly marks';

  @override
  String get unmarked => 'Unmarked';

  @override
  String get clear => 'Clear';

  @override
  String get attendance => 'Attendance';

  @override
  String get homework => 'Homework';

  @override
  String get present => 'Present';

  @override
  String get absent => 'Absent';

  @override
  String get complete => 'Complete';

  @override
  String get incomplete => 'Incomplete';

  @override
  String get skipped => 'Skipped';

  @override
  String get outside => 'Outside enrollment';

  @override
  String get bulk => 'Mark rest present';

  @override
  String get filtered => 'Showing';

  @override
  String get total => 'Whole class';

  @override
  String get eligibleLabel => 'Eligible';

  @override
  String get lessons => 'Lesson dates';

  @override
  String get move => 'Move lesson and any marks';

  @override
  String get skip => 'Skip';

  @override
  String get reinstate => 'Reinstate';

  @override
  String get none => 'No lessons this month';

  @override
  String get noMatch => 'No matching entries';

  @override
  String get export => 'Export';

  @override
  String get report => 'Monthly report';

  @override
  String get includePhone => 'Include phone numbers';

  @override
  String get fields =>
      'All enrolled students, IDs, names, fees, attendance and homework by date.';

  @override
  String get saveFile => 'Save to Files';

  @override
  String get share => 'Share';

  @override
  String get backup => 'Back up all data';

  @override
  String get backups => 'Backup and restore';

  @override
  String get restore => 'Restore backup';

  @override
  String get privacy => 'Anyone with this file can read private student data.';

  @override
  String get loss =>
      'Records are stored on this phone. Losing it or deleting the app can erase them. Backups include all phone numbers.';

  @override
  String get replace =>
      'Replace all records on this phone? Save a backup first to keep the current data.';

  @override
  String get invalid =>
      'Damaged backup, duplicate keys, or invalid record links.';

  @override
  String get formatError => 'Select a Class Register JSON backup.';

  @override
  String get versionError => 'Unsupported backup or database version.';

  @override
  String get settingsLabel => 'Settings';

  @override
  String get offline => 'Saved on this phone';

  @override
  String get choose => 'Choose month';

  @override
  String get record => 'Lesson';

  @override
  String get monday => 'Monday';

  @override
  String get tuesday => 'Tuesday';

  @override
  String get wednesday => 'Wednesday';

  @override
  String get thursday => 'Thursday';

  @override
  String get friday => 'Friday';

  @override
  String get saturday => 'Saturday';

  @override
  String get sunday => 'Sunday';

  @override
  String get shortDays => 'Mon Tue Wed Thu Fri Sat Sun';

  @override
  String get mark => 'Mark';

  @override
  String get language => 'Language';

  @override
  String get fee => 'Fee';

  @override
  String get welcome => 'Create your first class to start marking.';

  @override
  String get noStudents => 'Add your first student to start marking.';

  @override
  String get tapHint => 'Tap once for yes, twice for no, three times to clear.';

  @override
  String get heldToday => 'Class was held today';

  @override
  String get changeStart => 'Change start date';

  @override
  String get late => 'Joined after this class';

  @override
  String get include => 'Include';

  @override
  String get includeAll => 'Include all';

  @override
  String get includeInfo => 'Their joined date will change to';
}
