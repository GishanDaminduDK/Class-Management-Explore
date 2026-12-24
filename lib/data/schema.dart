const tables = {
  'classes':
      'id name normalized_name weekday first_date archived_at locked created_at updated_at',
  'class_students':
      'id class_id full_name phone_text phone_digits joined_on left_on created_at updated_at',
  'sessions':
      'id class_id scheduled_date actual_date state created_at updated_at',
  'weekly_marks':
      'class_id session_id student_id attendance homework created_at updated_at',
  'monthly_payments':
      'class_id student_id month_key status created_at updated_at',
  'settings': 'key value',
};
const stamps = 'created_at TEXT NOT NULL, updated_at TEXT NOT NULL';
const parent =
    'class_id TEXT NOT NULL REFERENCES classes(id) ON DELETE RESTRICT';
const studentFK =
    'FOREIGN KEY(class_id,student_id) REFERENCES class_students(class_id,id) ON DELETE RESTRICT';
String calendarCheck(String k) => "length($k)=10 AND date($k,'+0 days') IS $k";
final migration1 = [
  """CREATE TABLE classes(id TEXT PRIMARY KEY NOT NULL, name TEXT NOT NULL, normalized_name TEXT NOT NULL,
weekday INTEGER NOT NULL CHECK(weekday BETWEEN 1 AND 7), first_date TEXT NOT NULL CHECK(${calendarCheck('first_date')}),
archived_at TEXT, locked INTEGER NOT NULL DEFAULT 0 CHECK(locked IN (0,1)), $stamps) STRICT""",
  'CREATE UNIQUE INDEX active_names ON classes(normalized_name) WHERE archived_at IS NULL',
  """CREATE TABLE class_students(id TEXT PRIMARY KEY NOT NULL,$parent,full_name TEXT NOT NULL,phone_text TEXT NOT NULL,phone_digits TEXT NOT NULL,
joined_on TEXT NOT NULL CHECK(${calendarCheck('joined_on')}),left_on TEXT CHECK(left_on IS NULL OR (left_on>=joined_on AND ${calendarCheck('left_on')})),
$stamps, UNIQUE(class_id,id)) STRICT""",
  'CREATE INDEX roster ON class_students(class_id,joined_on,left_on)',
  """CREATE TABLE sessions(id TEXT PRIMARY KEY NOT NULL,$parent, scheduled_date TEXT NOT NULL CHECK(${calendarCheck('scheduled_date')}),
actual_date TEXT NOT NULL CHECK(${calendarCheck('actual_date')}), state TEXT NOT NULL CHECK(state IN ('scheduled','skipped')),
$stamps,UNIQUE(class_id,id), UNIQUE(class_id,scheduled_date), UNIQUE(class_id,actual_date)) STRICT""",
  """CREATE TABLE weekly_marks($parent,session_id TEXT NOT NULL,student_id TEXT NOT NULL,
attendance TEXT CHECK(attendance IN ('present','absent')),homework TEXT CHECK(homework IN ('complete','incomplete')),
$stamps, CHECK(attendance IS NOT NULL OR homework IS NOT NULL),PRIMARY KEY(class_id,session_id,student_id),
FOREIGN KEY(class_id,session_id) REFERENCES sessions(class_id,id) ON DELETE RESTRICT,$studentFK) STRICT""",
  """CREATE TABLE monthly_payments($parent,student_id TEXT NOT NULL,month_key TEXT NOT NULL CHECK(length(month_key)=7 AND date(month_key||'-01','+0 days') IS (month_key||'-01')),
status TEXT NOT NULL CHECK(status IN ('paid','unpaid')), $stamps, PRIMARY KEY(class_id,student_id,month_key),$studentFK) STRICT""",
  'CREATE INDEX fees ON monthly_payments(class_id,month_key)',
  "CREATE TABLE settings(key TEXT PRIMARY KEY NOT NULL CHECK(key='language'),value TEXT NOT NULL CHECK(value IN ('si','en'))) STRICT",
  "INSERT INTO settings VALUES ('language','si')",
];
