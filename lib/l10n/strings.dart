import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'strings_en.dart';
import 'strings_si.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of Strings
/// returned by `Strings.of(context)`.
///
/// Applications need to include `Strings.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/strings.dart';
///
/// return MaterialApp(
///   localizationsDelegates: Strings.localizationsDelegates,
///   supportedLocales: Strings.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the Strings.supportedLocales
/// property.
abstract class Strings {
  Strings(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static Strings of(BuildContext context) {
    return Localizations.of<Strings>(context, Strings)!;
  }

  static const LocalizationsDelegate<Strings> delegate = _StringsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('si'),
  ];

  /// No description provided for @classes.
  ///
  /// In en, this message translates to:
  /// **'Classes'**
  String get classes;

  /// No description provided for @newClass.
  ///
  /// In en, this message translates to:
  /// **'Create class'**
  String get newClass;

  /// No description provided for @editClass.
  ///
  /// In en, this message translates to:
  /// **'Edit class'**
  String get editClass;

  /// No description provided for @className.
  ///
  /// In en, this message translates to:
  /// **'Class name'**
  String get className;

  /// No description provided for @weekday.
  ///
  /// In en, this message translates to:
  /// **'Weekly lesson'**
  String get weekday;

  /// No description provided for @first.
  ///
  /// In en, this message translates to:
  /// **'First class date'**
  String get first;

  /// No description provided for @archive.
  ///
  /// In en, this message translates to:
  /// **'Archive class'**
  String get archive;

  /// No description provided for @archived.
  ///
  /// In en, this message translates to:
  /// **'Archived classes'**
  String get archived;

  /// No description provided for @archiveInfo.
  ///
  /// In en, this message translates to:
  /// **'Records will remain available to read and export. Restore to make changes.'**
  String get archiveInfo;

  /// No description provided for @activate.
  ///
  /// In en, this message translates to:
  /// **'Restore class'**
  String get activate;

  /// No description provided for @scheduleInfo.
  ///
  /// In en, this message translates to:
  /// **'This will regenerate the weekly dates starting on'**
  String get scheduleInfo;

  /// No description provided for @locked.
  ///
  /// In en, this message translates to:
  /// **'Schedule locked by marks or lesson changes.'**
  String get locked;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next lesson'**
  String get next;

  /// No description provided for @searchClasses.
  ///
  /// In en, this message translates to:
  /// **'Search classes'**
  String get searchClasses;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Name or phone'**
  String get search;

  /// No description provided for @monthView.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get monthView;

  /// No description provided for @week.
  ///
  /// In en, this message translates to:
  /// **'Mark week'**
  String get week;

  /// No description provided for @students.
  ///
  /// In en, this message translates to:
  /// **'Students'**
  String get students;

  /// No description provided for @student.
  ///
  /// In en, this message translates to:
  /// **'Student'**
  String get student;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add student'**
  String get add;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit student'**
  String get edit;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @tel.
  ///
  /// In en, this message translates to:
  /// **'Telephone number'**
  String get tel;

  /// No description provided for @join.
  ///
  /// In en, this message translates to:
  /// **'Joined'**
  String get join;

  /// No description provided for @left.
  ///
  /// In en, this message translates to:
  /// **'Last enrolled day'**
  String get left;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'End enrollment'**
  String get remove;

  /// No description provided for @removeInfo.
  ///
  /// In en, this message translates to:
  /// **'After this date the student leaves the active list. Earlier records stay available.'**
  String get removeInfo;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Remove end date'**
  String get resume;

  /// No description provided for @past.
  ///
  /// In en, this message translates to:
  /// **'Past students'**
  String get past;

  /// No description provided for @active.
  ///
  /// In en, this message translates to:
  /// **'Active students'**
  String get active;

  /// No description provided for @siblings.
  ///
  /// In en, this message translates to:
  /// **'This name and phone already exist in this class. Keep separate entries?'**
  String get siblings;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Enter a name.'**
  String get name;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Enter 7–15 digits with an optional leading +.'**
  String get phone;

  /// No description provided for @duplicate.
  ///
  /// In en, this message translates to:
  /// **'An active class already has this name. Choose another name.'**
  String get duplicate;

  /// No description provided for @dateError.
  ///
  /// In en, this message translates to:
  /// **'Check the date and its order.'**
  String get dateError;

  /// No description provided for @orphan.
  ///
  /// In en, this message translates to:
  /// **'This change would leave marks or fees outside enrollment or move marks into the future.'**
  String get orphan;

  /// No description provided for @occupied.
  ///
  /// In en, this message translates to:
  /// **'Choose a date without another lesson or reserved slot.'**
  String get occupied;

  /// No description provided for @clearFirst.
  ///
  /// In en, this message translates to:
  /// **'Clear all marks before skipping this lesson.'**
  String get clearFirst;

  /// No description provided for @future.
  ///
  /// In en, this message translates to:
  /// **'This class has not happened yet, so it cannot be marked.'**
  String get future;

  /// No description provided for @changed.
  ///
  /// In en, this message translates to:
  /// **'Records changed. Check the latest values.'**
  String get changed;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Could not complete the action. Check storage and try again.'**
  String get error;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @previous.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get previous;

  /// No description provided for @nextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get nextMonth;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get all;

  /// No description provided for @unpaid.
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get unpaid;

  /// No description provided for @paid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paid;

  /// No description provided for @fees.
  ///
  /// In en, this message translates to:
  /// **'Monthly fees'**
  String get fees;

  /// No description provided for @noFee.
  ///
  /// In en, this message translates to:
  /// **'Fee unmarked'**
  String get noFee;

  /// No description provided for @missing.
  ///
  /// In en, this message translates to:
  /// **'Missing weekly marks'**
  String get missing;

  /// No description provided for @unmarked.
  ///
  /// In en, this message translates to:
  /// **'Unmarked'**
  String get unmarked;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @attendance.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get attendance;

  /// No description provided for @homework.
  ///
  /// In en, this message translates to:
  /// **'Homework'**
  String get homework;

  /// No description provided for @present.
  ///
  /// In en, this message translates to:
  /// **'Present'**
  String get present;

  /// No description provided for @absent.
  ///
  /// In en, this message translates to:
  /// **'Absent'**
  String get absent;

  /// No description provided for @complete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get complete;

  /// No description provided for @incomplete.
  ///
  /// In en, this message translates to:
  /// **'Incomplete'**
  String get incomplete;

  /// No description provided for @skipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get skipped;

  /// No description provided for @outside.
  ///
  /// In en, this message translates to:
  /// **'Outside enrollment'**
  String get outside;

  /// No description provided for @bulk.
  ///
  /// In en, this message translates to:
  /// **'Mark rest present'**
  String get bulk;

  /// No description provided for @filtered.
  ///
  /// In en, this message translates to:
  /// **'Showing'**
  String get filtered;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Whole class'**
  String get total;

  /// No description provided for @eligibleLabel.
  ///
  /// In en, this message translates to:
  /// **'Eligible'**
  String get eligibleLabel;

  /// No description provided for @lessons.
  ///
  /// In en, this message translates to:
  /// **'Lesson dates'**
  String get lessons;

  /// No description provided for @move.
  ///
  /// In en, this message translates to:
  /// **'Move lesson and any marks'**
  String get move;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @reinstate.
  ///
  /// In en, this message translates to:
  /// **'Reinstate'**
  String get reinstate;

  /// No description provided for @none.
  ///
  /// In en, this message translates to:
  /// **'No lessons this month'**
  String get none;

  /// No description provided for @noMatch.
  ///
  /// In en, this message translates to:
  /// **'No matching entries'**
  String get noMatch;

  /// No description provided for @export.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get export;

  /// No description provided for @report.
  ///
  /// In en, this message translates to:
  /// **'Monthly report'**
  String get report;

  /// No description provided for @includePhone.
  ///
  /// In en, this message translates to:
  /// **'Include phone numbers'**
  String get includePhone;

  /// No description provided for @fields.
  ///
  /// In en, this message translates to:
  /// **'All enrolled students, IDs, names, fees, attendance and homework by date.'**
  String get fields;

  /// No description provided for @saveFile.
  ///
  /// In en, this message translates to:
  /// **'Save to Files'**
  String get saveFile;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @backup.
  ///
  /// In en, this message translates to:
  /// **'Back up all data'**
  String get backup;

  /// No description provided for @backups.
  ///
  /// In en, this message translates to:
  /// **'Backup and restore'**
  String get backups;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore backup'**
  String get restore;

  /// No description provided for @privacy.
  ///
  /// In en, this message translates to:
  /// **'Anyone with this file can read private student data.'**
  String get privacy;

  /// No description provided for @loss.
  ///
  /// In en, this message translates to:
  /// **'Records are stored on this phone. Losing it or deleting the app can erase them. Backups include all phone numbers.'**
  String get loss;

  /// No description provided for @replace.
  ///
  /// In en, this message translates to:
  /// **'Replace all records on this phone? Save a backup first to keep the current data.'**
  String get replace;

  /// No description provided for @invalid.
  ///
  /// In en, this message translates to:
  /// **'Damaged backup, duplicate keys, or invalid record links.'**
  String get invalid;

  /// No description provided for @formatError.
  ///
  /// In en, this message translates to:
  /// **'Select a Class Register JSON backup.'**
  String get formatError;

  /// No description provided for @versionError.
  ///
  /// In en, this message translates to:
  /// **'Unsupported backup or database version.'**
  String get versionError;

  /// No description provided for @settingsLabel.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsLabel;

  /// No description provided for @offline.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone'**
  String get offline;

  /// No description provided for @choose.
  ///
  /// In en, this message translates to:
  /// **'Choose month'**
  String get choose;

  /// No description provided for @record.
  ///
  /// In en, this message translates to:
  /// **'Lesson'**
  String get record;

  /// No description provided for @monday.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get monday;

  /// No description provided for @tuesday.
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get tuesday;

  /// No description provided for @wednesday.
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get wednesday;

  /// No description provided for @thursday.
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get thursday;

  /// No description provided for @friday.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get friday;

  /// No description provided for @saturday.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get saturday;

  /// No description provided for @sunday.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get sunday;

  /// No description provided for @shortDays.
  ///
  /// In en, this message translates to:
  /// **'Mon Tue Wed Thu Fri Sat Sun'**
  String get shortDays;

  /// No description provided for @mark.
  ///
  /// In en, this message translates to:
  /// **'Mark'**
  String get mark;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @fee.
  ///
  /// In en, this message translates to:
  /// **'Fee'**
  String get fee;

  /// No description provided for @welcome.
  ///
  /// In en, this message translates to:
  /// **'Create your first class to start marking.'**
  String get welcome;

  /// No description provided for @noStudents.
  ///
  /// In en, this message translates to:
  /// **'Add your first student to start marking.'**
  String get noStudents;

  /// No description provided for @tapHint.
  ///
  /// In en, this message translates to:
  /// **'Tap once for yes, twice for no, three times to clear.'**
  String get tapHint;

  /// No description provided for @heldToday.
  ///
  /// In en, this message translates to:
  /// **'Class was held today'**
  String get heldToday;

  /// No description provided for @changeStart.
  ///
  /// In en, this message translates to:
  /// **'Change start date'**
  String get changeStart;

  /// No description provided for @late.
  ///
  /// In en, this message translates to:
  /// **'Joined after this class'**
  String get late;

  /// No description provided for @include.
  ///
  /// In en, this message translates to:
  /// **'Include'**
  String get include;

  /// No description provided for @includeAll.
  ///
  /// In en, this message translates to:
  /// **'Include all'**
  String get includeAll;

  /// No description provided for @includeInfo.
  ///
  /// In en, this message translates to:
  /// **'Their joined date will change to'**
  String get includeInfo;
}

class _StringsDelegate extends LocalizationsDelegate<Strings> {
  const _StringsDelegate();

  @override
  Future<Strings> load(Locale locale) {
    return SynchronousFuture<Strings>(lookupStrings(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'si'].contains(locale.languageCode);

  @override
  bool shouldReload(_StringsDelegate old) => false;
}

Strings lookupStrings(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return StringsEn();
    case 'si':
      return StringsSi();
  }

  throw FlutterError(
    'Strings.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
