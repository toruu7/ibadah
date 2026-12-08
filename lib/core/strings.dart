import 'prayer.dart';
import 'settings.dart';

/// All user-facing text in English and Bangla. Pure Dart so the alert planner can
/// use it without Flutter.
///
/// The Alert Status screen is a troubleshooting tool and stays in English.
abstract class L {
  const L();

  static const en = _En();
  static const bn = _Bn();

  /// [systemLanguage] is the phone's language code, e.g. "bn" or "en".
  static L of(AppLanguage lang, String systemLanguage) => switch (lang) {
    AppLanguage.en => en,
    AppLanguage.bn => bn,
    AppLanguage.system => systemLanguage == 'bn' ? bn : en,
  };

  /// Locale for date and number formatting.
  String get locale;

  /// Converts ASCII digits to this language's digits.
  String n(Object value) => value.toString();

  String prayer(Prayer p);
  List<String> get hijriMonths;
  String get ah;

  // Tabs and titles
  String get appName;
  String get salahTimes;
  String get qibla;
  String get settings;

  // Home
  String get timeFor;
  String get freshStart;
  String nextUpAt(String prayer, String time);
  String get after;
  String get hours;
  String get mins;
  String get secs;
  String get noLocation;
  String get setLocationForTimes;
  String get dailyHadith;
  String hadithRef(String collection, int number);
  String get hadithOffline;
  String get retry;

  // Ramadan
  String ramadanDay(int day);
  String get suhoorEnds;
  String get iftar;
  String get imsak;
  String untilSuhoorEnds(String left);
  String untilIftar(String left);

  // Times
  String get today;
  String get tomorrow;
  String get yesterday;
  String get sunrise;
  String get sunset;
  String get alertOn;
  String get alertOff;
  String get monthlyTimetable;

  // Timetable
  String get date;
  String get share;
  String get shareImage;
  String get sharePdf;
  String timetableTitle(String month, String city);
  String get timetableFooter;

  // Notifications
  String alertTitle(Prayer p);
  String alertBody(Prayer p, String time);
  String reminderTitle(Prayer p, int mins);
  String reminderBody(Prayer p, String time);
  String get suhoorTitle;
  String suhoorBody(String fajrTime, int mins);
  String get renewalTitle;
  String get renewalBody;

  // Widget
  String get widgetNext;
  String get widgetThen;
  /// Countdown format; %s is replaced by the remaining time.
  String get widgetIn;
  String get widgetOpenApp;
  String get widgetToRefresh;

  // Settings
  String get prayerAlerts;
  String get endOfFajr;
  String get lastThirdOfNight;
  String get reminderBefore;
  String get off;
  String minutes(int m);
  String style(AlertStyle s);
  String get ramadanSection;
  String get suhoorAlarm;
  String get suhoorAlarmHelp;
  String get timesSection;
  String get adjustTimes;
  String get adjustTimesHelp;
  String get hijriAdjust;
  String get hijriAdjustHelp;
  String days(int d);
  String get reset;
  String get location;
  String get useMyLocation;
  String get currentPlace;
  String get city;
  String get notSet;
  String get updateLocation;
  String get locationFooterAuto;
  String get locationFooterManual;
  String get reliability;
  String get reliabilityFooter;
  String get notifications;
  String get notificationsWhy;
  String get exactAlarms;
  String get exactAlarmsWhy;
  String get unrestrictedBattery;
  String get batteryWhy;
  String get allowed;
  String get allow;
  String get phoneInstructions;
  String get alertStatus;
  String get noAlertsBooked;
  String alertsBookedUntil(int count, String date);
  String get appearance;
  String get language;
  String languageName(AppLanguage l);
  String get themeMode;
  String themeName(AppThemeMode m);
  String get colorScheme;
  String colorName(String c);
  String get about;

  // Banner
  String get bannerNotificationsOff;
  String get bannerAllowExact;
  String get bannerBattery;

  // Qibla
  String get qiblaNoLocation;
  String qiblaNoCompass(String deg);
  String get qiblaWaiting;
  String get qiblaFacing;
  String qiblaTurn(bool right, String deg);
  String get qiblaHelp;
  String get qiblaBearing;
  String get distanceToMakkah;
  String km(int km);

  // City picker
  String get chooseCity;
  String get search;

  // Onboarding
  String get obWelcomeTitle;
  String get obWelcomeBody;
  String get obGetStarted;
  String get obLocationTitle;
  String get obLocationBody;
  String get obLocationDenied;
  String get obLocationFailed;
  String get obNotifTitle;
  String get obNotifBody;
  String get obExactTitle;
  String get obExactBody;
  String get obOpenSetting;
  String get obBatteryTitle;
  String get obBatteryBody;
  String get obDoneTitle;
  String obDoneBody(String city);
  String get obDoneNoLocation;
  String get obStart;
  String get notNow;
}

class _En extends L {
  const _En();

  @override
  String get locale => 'en';

  @override
  String prayer(Prayer p) => switch (p) {
    Prayer.fajr => 'Fajr',
    Prayer.sunrise => 'Sunrise',
    Prayer.dhuhr => 'Dhuhr',
    Prayer.asr => 'Asr',
    Prayer.maghrib => 'Maghrib',
    Prayer.isha => 'Isha',
    Prayer.qiyam => 'Qiyam',
  };

  @override
  List<String> get hijriMonths => const [
    'Muharram',
    'Safar',
    'Rabi al-Awwal',
    'Rabi al-Thani',
    'Jumada al-Awwal',
    'Jumada al-Thani',
    'Rajab',
    'Shaban',
    'Ramadan',
    'Shawwal',
    'Dhul Qadah',
    'Dhul Hijjah',
  ];
  @override
  String get ah => 'AH';

  @override
  String get appName => 'Ibadah';
  @override
  String get salahTimes => 'Salah Times';
  @override
  String get qibla => 'Qibla';
  @override
  String get settings => 'Settings';

  @override
  String get timeFor => 'Time for';
  @override
  String get freshStart => 'A Fresh Start';
  @override
  String nextUpAt(String prayer, String time) => 'Next up is $prayer at $time';
  @override
  String get after => 'After';
  @override
  String get hours => 'Hours';
  @override
  String get mins => 'Mins';
  @override
  String get secs => 'Secs';
  @override
  String get noLocation => 'No location';
  @override
  String get setLocationForTimes =>
      'Set your location in Settings to see prayer times.';
  @override
  String get dailyHadith => 'Daily Hadith';
  @override
  String hadithRef(String collection, int number) => '$collection, no. $number';
  @override
  String get hadithOffline =>
      'Connect to the internet once to download the hadith collection.';
  @override
  String get retry => 'Retry';

  @override
  String ramadanDay(int day) => 'Ramadan $day';
  @override
  String get suhoorEnds => 'Suhoor ends';
  @override
  String get iftar => 'Iftar';
  @override
  String get imsak => 'Imsak';
  @override
  String untilSuhoorEnds(String left) => '$left until Suhoor ends';
  @override
  String untilIftar(String left) => '$left until Iftar';

  @override
  String get today => 'Today';
  @override
  String get tomorrow => 'Tomorrow';
  @override
  String get yesterday => 'Yesterday';
  @override
  String get sunrise => 'Sunrise';
  @override
  String get sunset => 'Sunset';
  @override
  String get alertOn => 'Alert on';
  @override
  String get alertOff => 'Alert off';
  @override
  String get monthlyTimetable => 'Monthly timetable';

  @override
  String get date => 'Date';
  @override
  String get share => 'Share';
  @override
  String get shareImage => 'Share as image';
  @override
  String get sharePdf => 'Share as PDF';
  @override
  String timetableTitle(String month, String city) =>
      city.isEmpty ? month : '$month · $city';
  @override
  String get timetableFooter =>
      'Muslim World League, Shafi Asr · Made with Ibadah';

  @override
  String alertTitle(Prayer p) => prayer(p);
  @override
  String alertBody(Prayer p, String time) => switch (p) {
    Prayer.sunrise => 'Fajr time has ended · $time',
    Prayer.qiyam => 'The last third of the night has begun · $time',
    _ => 'It is time for ${prayer(p)} · $time',
  };
  @override
  String reminderTitle(Prayer p, int mins) => '${prayer(p)} in $mins min';
  @override
  String reminderBody(Prayer p, String time) => '${prayer(p)} begins at $time';
  @override
  String get suhoorTitle => 'Suhoor';
  @override
  String suhoorBody(String fajrTime, int mins) =>
      'Fajr is at $fajrTime, in $mins min.';
  @override
  String get renewalTitle => 'Open Ibadah to keep alerts running';
  @override
  String get renewalBody =>
      'Prayer alerts are booked for two more days. Opening the app books the '
      'next few weeks.';

  @override
  String get widgetNext => 'Next prayer';
  @override
  String get widgetThen => 'Then';
  @override
  String get widgetIn => 'in %s';
  @override
  String get widgetOpenApp => 'Open app';
  @override
  String get widgetToRefresh => 'to refresh times';

  @override
  String get prayerAlerts => 'Prayer alerts';
  @override
  String get endOfFajr => 'End of Fajr time';
  @override
  String get lastThirdOfNight => 'Last third of the night';
  @override
  String get reminderBefore => 'Reminder before prayer';
  @override
  String get off => 'Off';
  @override
  String minutes(int m) => '$m min';
  @override
  String style(AlertStyle s) => switch (s) {
    AlertStyle.sound => 'Sound',
    AlertStyle.vibrate => 'Vibrate only',
    AlertStyle.silent => 'Silent',
  };
  @override
  String get ramadanSection => 'Ramadan';
  @override
  String get suhoorAlarm => 'Suhoor alarm';
  @override
  String get suhoorAlarmHelp =>
      'In Ramadan, a wake-up alert before Fajr. The home screen also shows '
      'Suhoor and Iftar times.';
  @override
  String get timesSection => 'Times';
  @override
  String get adjustTimes => 'Adjust prayer times';
  @override
  String get adjustTimesHelp =>
      'Move a time earlier or later to match your local mosque. Alerts and the '
      'widget follow.';
  @override
  String get hijriAdjust => 'Hijri date';
  @override
  String get hijriAdjustHelp => 'Shift the Hijri date to match local moon sighting.';
  @override
  String days(int d) => d == 0
      ? 'As calculated'
      : '${d > 0 ? '+' : ''}$d day${d.abs() == 1 ? '' : 's'}';
  @override
  String get reset => 'Reset';
  @override
  String get location => 'Location';
  @override
  String get useMyLocation => 'Use my location';
  @override
  String get currentPlace => 'Current place';
  @override
  String get city => 'City';
  @override
  String get notSet => 'Not set';
  @override
  String get updateLocation => 'Update location';
  @override
  String get locationFooterAuto =>
      'Your location is read only while the app is open, never in the background.';
  @override
  String get locationFooterManual => 'Times are calculated for the chosen city.';
  @override
  String get reliability => 'Reliability';
  @override
  String get reliabilityFooter =>
      'Some phones (Xiaomi, Oppo, Vivo, Samsung and others) stop alerts to save '
      'battery. Force-stopping the app also cancels them; opening the app books '
      'them again.';
  @override
  String get notifications => 'Notifications';
  @override
  String get notificationsWhy => 'Needed to show any alert.';
  @override
  String get exactAlarms => 'Exact alarms';
  @override
  String get exactAlarmsWhy => 'Without this, alerts can be minutes late.';
  @override
  String get unrestrictedBattery => 'Unrestricted battery';
  @override
  String get batteryWhy => 'Stops the system from delaying or dropping alerts.';
  @override
  String get allowed => 'Allowed';
  @override
  String get allow => 'Allow';
  @override
  String get phoneInstructions => 'Instructions for my phone';
  @override
  String get alertStatus => 'Alert status';
  @override
  String get noAlertsBooked => 'No alerts booked';
  @override
  String alertsBookedUntil(int count, String date) =>
      '$count alerts booked until $date';
  @override
  String get appearance => 'Appearance';
  @override
  String get language => 'Language';
  @override
  String languageName(AppLanguage l) => switch (l) {
    AppLanguage.system => 'System',
    AppLanguage.en => 'English',
    AppLanguage.bn => 'বাংলা',
  };
  @override
  String get themeMode => 'Theme Mode';
  @override
  String themeName(AppThemeMode m) => switch (m) {
    AppThemeMode.system => 'System',
    AppThemeMode.light => 'Light',
    AppThemeMode.dark => 'Dark',
  };
  @override
  String get colorScheme => 'Color Scheme';
  @override
  String colorName(String c) => c;
  @override
  String get about =>
      'Muslim World League, Shafi Asr · Hadith: Forty Hadith of an-Nawawi '
      '(fawazahmed0/hadith-api, public domain)';

  @override
  String get bannerNotificationsOff =>
      'Notifications are off. Tap to turn them on.';
  @override
  String get bannerAllowExact => 'Alerts may be late: allow exact alarms.';
  @override
  String get bannerBattery => 'Alerts may be late: battery saver can stop them.';

  @override
  String get qiblaNoLocation => 'Set your location in Settings to find the Qibla.';
  @override
  String qiblaNoCompass(String deg) =>
      'This phone has no compass. Face $deg° from north.';
  @override
  String get qiblaWaiting => 'Waiting for the compass…';
  @override
  String get qiblaFacing => 'You are facing the Qibla';
  @override
  String qiblaTurn(bool right, String deg) =>
      'Turn ${right ? 'right' : 'left'} $deg°';
  @override
  String get qiblaHelp =>
      'Hold the phone flat, away from magnets and metal. If the direction looks '
      'wrong, move the phone in a figure-eight to calibrate.';
  @override
  String get qiblaBearing => 'Qibla bearing';
  @override
  String get distanceToMakkah => 'Distance to Makkah';
  @override
  String km(int km) => '$km km';

  @override
  String get chooseCity => 'Choose City';
  @override
  String get search => 'Search';

  @override
  String get obWelcomeTitle => 'Assalamu alaikum';
  @override
  String get obWelcomeBody =>
      'Ibadah shows prayer times for where you are and alerts you when each '
      'prayer begins, even when the app is closed.\n\nA few quick steps make sure '
      'the alerts arrive on time.';
  @override
  String get obGetStarted => 'Get started';
  @override
  String get obLocationTitle => 'Where are you?';
  @override
  String get obLocationBody =>
      'Prayer times depend on your location. Ibadah reads it only while the app '
      'is open, never in the background.';
  @override
  String get obLocationDenied =>
      'Location was not allowed. Choose a city instead.';
  @override
  String get obLocationFailed =>
      'Could not get a location. Turn on location or choose a city.';
  @override
  String get obNotifTitle => 'Allow notifications';
  @override
  String get obNotifBody =>
      'Needed to alert you at each prayer time. You choose which prayers in '
      'Settings.';
  @override
  String get obExactTitle => 'Allow exact alarms';
  @override
  String get obExactBody =>
      'Android needs this so alerts fire at the exact minute. On the next screen, '
      'turn on "Allow setting alarms and reminders", then come back.';
  @override
  String get obOpenSetting => 'Open setting';
  @override
  String get obBatteryTitle => 'Keep alerts running';
  @override
  String get obBatteryBody =>
      'Battery saving can delay or drop alerts, especially on Xiaomi, Oppo, Vivo '
      'and Samsung phones. Allow Ibadah to run without battery restrictions.';
  @override
  String get obDoneTitle => 'All set';
  @override
  String obDoneBody(String city) =>
      'Prayer times for $city are ready. Opening the app now and then keeps the '
      'next few weeks of alerts booked.';
  @override
  String get obDoneNoLocation =>
      'You can set your location any time in Settings.';
  @override
  String get obStart => 'Start';
  @override
  String get notNow => 'Not now';
}

class _Bn extends L {
  const _Bn();

  @override
  String get locale => 'bn';

  static const _digits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];

  @override
  String n(Object value) => value.toString().replaceAllMapped(
    RegExp('[0-9]'),
    (m) => _digits[m[0]!.codeUnitAt(0) - 48],
  );

  @override
  String prayer(Prayer p) => switch (p) {
    Prayer.fajr => 'ফজর',
    Prayer.sunrise => 'সূর্যোদয়',
    Prayer.dhuhr => 'যোহর',
    Prayer.asr => 'আসর',
    Prayer.maghrib => 'মাগরিব',
    Prayer.isha => 'ইশা',
    Prayer.qiyam => 'তাহাজ্জুদ',
  };

  @override
  List<String> get hijriMonths => const [
    'মুহাররম',
    'সফর',
    'রবিউল আউয়াল',
    'রবিউস সানি',
    'জমাদিউল আউয়াল',
    'জমাদিউস সানি',
    'রজব',
    'শাবান',
    'রমজান',
    'শাওয়াল',
    'জিলকদ',
    'জিলহজ',
  ];
  @override
  String get ah => 'হিজরি';

  @override
  String get appName => 'ইবাদাহ';
  @override
  String get salahTimes => 'নামাজের সময়';
  @override
  String get qibla => 'কিবলা';
  @override
  String get settings => 'সেটিংস';

  @override
  String get timeFor => 'এখন চলছে';
  @override
  String get freshStart => 'নতুন দিনের শুরু';
  @override
  String nextUpAt(String prayer, String time) => 'পরবর্তী $prayer, $time-এ';
  @override
  String get after => 'বাকি';
  @override
  String get hours => 'ঘণ্টা';
  @override
  String get mins => 'মিনিট';
  @override
  String get secs => 'সেকেন্ড';
  @override
  String get noLocation => 'অবস্থান নেই';
  @override
  String get setLocationForTimes =>
      'নামাজের সময় দেখতে সেটিংসে আপনার অবস্থান দিন।';
  @override
  String get dailyHadith => 'আজকের হাদিস';
  @override
  String hadithRef(String collection, int number) =>
      'চল্লিশ হাদিস (ইমাম নববী), নং ${n(number)}';
  @override
  String get hadithOffline =>
      'হাদিস সংকলন নামাতে একবার ইন্টারনেটে যুক্ত হোন।';
  @override
  String get retry => 'আবার চেষ্টা';

  @override
  String ramadanDay(int day) => 'রমজান ${n(day)}';
  @override
  String get suhoorEnds => 'সেহরির শেষ';
  @override
  String get iftar => 'ইফতার';
  @override
  String get imsak => 'ইমসাক';
  @override
  String untilSuhoorEnds(String left) => 'সেহরি শেষ হতে $left';
  @override
  String untilIftar(String left) => 'ইফতারের $left বাকি';

  @override
  String get today => 'আজ';
  @override
  String get tomorrow => 'আগামীকাল';
  @override
  String get yesterday => 'গতকাল';
  @override
  String get sunrise => 'সূর্যোদয়';
  @override
  String get sunset => 'সূর্যাস্ত';
  @override
  String get alertOn => 'অ্যালার্ট চালু';
  @override
  String get alertOff => 'অ্যালার্ট বন্ধ';
  @override
  String get monthlyTimetable => 'মাসিক সময়সূচি';

  @override
  String get date => 'তারিখ';
  @override
  String get share => 'শেয়ার';
  @override
  String get shareImage => 'ছবি হিসেবে শেয়ার';
  @override
  String get sharePdf => 'PDF হিসেবে শেয়ার';
  @override
  String timetableTitle(String month, String city) =>
      city.isEmpty ? month : '$month · $city';
  @override
  String get timetableFooter =>
      'মুসলিম ওয়ার্ল্ড লীগ, শাফেয়ী আসর · ইবাদাহ অ্যাপ';

  @override
  String alertTitle(Prayer p) => prayer(p);
  @override
  String alertBody(Prayer p, String time) => switch (p) {
    Prayer.sunrise => 'ফজরের সময় শেষ · $time',
    Prayer.qiyam => 'রাতের শেষ তৃতীয়াংশ শুরু হয়েছে · $time',
    _ => '${_of(prayer(p))} সময় হয়েছে · $time',
  };
  @override
  String reminderTitle(Prayer p, int mins) =>
      '${n(mins)} মিনিট পর ${prayer(p)}';
  @override
  String reminderBody(Prayer p, String time) =>
      '${prayer(p)} শুরু হবে $time-এ';
  /// Genitive: ফজর → ফজরের, ইশা → ইশার.
  static String _of(String w) => w.endsWith('া') ? '$wর' : '$wের';

  @override
  String get suhoorTitle => 'সেহরি';
  @override
  String suhoorBody(String fajrTime, int mins) =>
      'ফজর $fajrTime-এ, আর ${n(mins)} মিনিট বাকি।';
  @override
  String get renewalTitle => 'অ্যালার্ট চালু রাখতে ইবাদাহ খুলুন';
  @override
  String get renewalBody =>
      'আর দুই দিনের অ্যালার্ট বুক করা আছে। অ্যাপ খুললে পরের কয়েক সপ্তাহের '
      'অ্যালার্ট বুক হবে।';

  @override
  String get widgetNext => 'পরবর্তী নামাজ';
  @override
  String get widgetThen => 'তারপর';
  @override
  String get widgetIn => '%s বাকি';
  @override
  String get widgetOpenApp => 'অ্যাপ খুলুন';
  @override
  String get widgetToRefresh => 'সময় হালনাগাদ করতে';

  @override
  String get prayerAlerts => 'নামাজের অ্যালার্ট';
  @override
  String get endOfFajr => 'ফজরের সময় শেষ';
  @override
  String get lastThirdOfNight => 'রাতের শেষ তৃতীয়াংশ';
  @override
  String get reminderBefore => 'নামাজের আগে মনে করানো';
  @override
  String get off => 'বন্ধ';
  @override
  String minutes(int m) => '${n(m)} মিনিট';
  @override
  String style(AlertStyle s) => switch (s) {
    AlertStyle.sound => 'শব্দ',
    AlertStyle.vibrate => 'শুধু কম্পন',
    AlertStyle.silent => 'নীরব',
  };
  @override
  String get ramadanSection => 'রমজান';
  @override
  String get suhoorAlarm => 'সেহরির অ্যালার্ম';
  @override
  String get suhoorAlarmHelp =>
      'রমজানে ফজরের আগে ঘুম ভাঙানোর অ্যালার্ট। হোম পেজে সেহরি ও ইফতারের সময়ও '
      'দেখাবে।';
  @override
  String get timesSection => 'সময়';
  @override
  String get adjustTimes => 'নামাজের সময় সমন্বয়';
  @override
  String get adjustTimesHelp =>
      'আপনার মসজিদের সাথে মেলাতে সময় আগে বা পরে নিন। অ্যালার্ট ও উইজেটও সেই '
      'অনুযায়ী চলবে।';
  @override
  String get hijriAdjust => 'হিজরি তারিখ';
  @override
  String get hijriAdjustHelp =>
      'স্থানীয় চাঁদ দেখার সাথে মেলাতে হিজরি তারিখ সরান।';
  @override
  String days(int d) => d == 0
      ? 'হিসাব অনুযায়ী'
      : '${d > 0 ? '+' : '−'}${n(d.abs())} দিন';
  @override
  String get reset => 'রিসেট';
  @override
  String get location => 'অবস্থান';
  @override
  String get useMyLocation => 'আমার অবস্থান ব্যবহার করুন';
  @override
  String get currentPlace => 'বর্তমান স্থান';
  @override
  String get city => 'শহর';
  @override
  String get notSet => 'দেওয়া হয়নি';
  @override
  String get updateLocation => 'অবস্থান হালনাগাদ';
  @override
  String get locationFooterAuto =>
      'অ্যাপ খোলা থাকলেই শুধু অবস্থান পড়া হয়, ব্যাকগ্রাউন্ডে কখনো নয়।';
  @override
  String get locationFooterManual => 'বেছে নেওয়া শহরের জন্য সময় হিসাব করা হয়।';
  @override
  String get reliability => 'নির্ভরযোগ্যতা';
  @override
  String get reliabilityFooter =>
      'কিছু ফোন (শাওমি, অপো, ভিভো, স্যামসাং ইত্যাদি) ব্যাটারি বাঁচাতে অ্যালার্ট '
      'বন্ধ করে দেয়। অ্যাপ ফোর্স-স্টপ করলেও অ্যালার্ট বাতিল হয়; অ্যাপ খুললে '
      'আবার বুক হয়।';
  @override
  String get notifications => 'নোটিফিকেশন';
  @override
  String get notificationsWhy => 'যেকোনো অ্যালার্ট দেখাতে দরকার।';
  @override
  String get exactAlarms => 'সঠিক সময়ের অ্যালার্ম';
  @override
  String get exactAlarmsWhy => 'এটি ছাড়া অ্যালার্ট কয়েক মিনিট দেরিতে আসতে পারে।';
  @override
  String get unrestrictedBattery => 'ব্যাটারি সীমাবদ্ধতা ছাড়া';
  @override
  String get batteryWhy => 'সিস্টেম যেন অ্যালার্ট দেরি বা বাতিল না করে।';
  @override
  String get allowed => 'অনুমতি আছে';
  @override
  String get allow => 'অনুমতি দিন';
  @override
  String get phoneInstructions => 'আমার ফোনের জন্য নির্দেশনা';
  @override
  String get alertStatus => 'অ্যালার্টের অবস্থা';
  @override
  String get noAlertsBooked => 'কোনো অ্যালার্ট বুক করা নেই';
  @override
  String alertsBookedUntil(int count, String date) =>
      '$date পর্যন্ত ${n(count)}টি অ্যালার্ট বুক করা';
  @override
  String get appearance => 'দেখতে কেমন';
  @override
  String get language => 'ভাষা';
  @override
  String languageName(AppLanguage l) => switch (l) {
    AppLanguage.system => 'ফোনের ভাষা',
    AppLanguage.en => 'English',
    AppLanguage.bn => 'বাংলা',
  };
  @override
  String get themeMode => 'থিম';
  @override
  String themeName(AppThemeMode m) => switch (m) {
    AppThemeMode.system => 'ফোন অনুযায়ী',
    AppThemeMode.light => 'হালকা',
    AppThemeMode.dark => 'গাঢ়',
  };
  @override
  String get colorScheme => 'রঙ';
  @override
  String colorName(String c) => switch (c) {
    'Purple' => 'বেগুনি',
    'Blue' => 'নীল',
    'Green' => 'সবুজ',
    'Red' => 'লাল',
    _ => c,
  };
  @override
  String get about =>
      'মুসলিম ওয়ার্ল্ড লীগ, শাফেয়ী আসর · হাদিস: ইমাম নববীর চল্লিশ হাদিস '
      '(fawazahmed0/hadith-api, পাবলিক ডোমেইন)';

  @override
  String get bannerNotificationsOff =>
      'নোটিফিকেশন বন্ধ। চালু করতে ট্যাপ করুন।';
  @override
  String get bannerAllowExact =>
      'অ্যালার্ট দেরিতে আসতে পারে: সঠিক সময়ের অ্যালার্মের অনুমতি দিন।';
  @override
  String get bannerBattery =>
      'অ্যালার্ট দেরিতে আসতে পারে: ব্যাটারি সেভার বন্ধ করে দিতে পারে।';

  @override
  String get qiblaNoLocation => 'কিবলা খুঁজতে সেটিংসে আপনার অবস্থান দিন।';
  @override
  String qiblaNoCompass(String deg) =>
      'এই ফোনে কম্পাস নেই। উত্তর থেকে ${n(deg)}° দিকে মুখ করুন।';
  @override
  String get qiblaWaiting => 'কম্পাসের অপেক্ষা…';
  @override
  String get qiblaFacing => 'আপনি কিবলামুখী';
  @override
  String qiblaTurn(bool right, String deg) =>
      '${right ? 'ডানে' : 'বামে'} ${n(deg)}° ঘুরুন';
  @override
  String get qiblaHelp =>
      'ফোনটি সমতলভাবে ধরুন, চুম্বক ও ধাতু থেকে দূরে। দিক ভুল মনে হলে ফোনটি '
      '৮-এর মতো করে ঘুরিয়ে ক্যালিব্রেট করুন।';
  @override
  String get qiblaBearing => 'কিবলার দিক';
  @override
  String get distanceToMakkah => 'মক্কার দূরত্ব';
  @override
  String km(int km) => '${n(km)} কিমি';

  @override
  String get chooseCity => 'শহর বেছে নিন';
  @override
  String get search => 'খুঁজুন';

  @override
  String get obWelcomeTitle => 'আসসালামু আলাইকুম';
  @override
  String get obWelcomeBody =>
      'ইবাদাহ আপনার এলাকার নামাজের সময় দেখায় এবং প্রতিটি নামাজের সময় শুরু হলে '
      'অ্যালার্ট দেয়, অ্যাপ বন্ধ থাকলেও।\n\nকয়েকটি ছোট ধাপ নিশ্চিত করবে যেন '
      'অ্যালার্ট সময়মতো আসে।';
  @override
  String get obGetStarted => 'শুরু করুন';
  @override
  String get obLocationTitle => 'আপনি কোথায়?';
  @override
  String get obLocationBody =>
      'নামাজের সময় আপনার অবস্থানের ওপর নির্ভর করে। ইবাদাহ শুধু অ্যাপ খোলা '
      'থাকলে অবস্থান পড়ে, ব্যাকগ্রাউন্ডে কখনো নয়।';
  @override
  String get obLocationDenied =>
      'অবস্থানের অনুমতি দেওয়া হয়নি। এর বদলে একটি শহর বেছে নিন।';
  @override
  String get obLocationFailed =>
      'অবস্থান পাওয়া যায়নি। লোকেশন চালু করুন বা একটি শহর বেছে নিন।';
  @override
  String get obNotifTitle => 'নোটিফিকেশনের অনুমতি দিন';
  @override
  String get obNotifBody =>
      'প্রতিটি নামাজের সময় অ্যালার্ট দিতে দরকার। কোন নামাজের অ্যালার্ট চান, '
      'সেটিংসে বেছে নিতে পারবেন।';
  @override
  String get obExactTitle => 'সঠিক সময়ের অ্যালার্মের অনুমতি দিন';
  @override
  String get obExactBody =>
      'অ্যালার্ট যেন ঠিক মিনিটে আসে, সেজন্য অ্যান্ড্রয়েডে এটি দরকার। পরের '
      'স্ক্রিনে "Allow setting alarms and reminders" চালু করে ফিরে আসুন।';
  @override
  String get obOpenSetting => 'সেটিং খুলুন';
  @override
  String get obBatteryTitle => 'অ্যালার্ট চালু রাখুন';
  @override
  String get obBatteryBody =>
      'ব্যাটারি সেভার অ্যালার্ট দেরি বা বাতিল করতে পারে, বিশেষ করে শাওমি, অপো, '
      'ভিভো ও স্যামসাং ফোনে। ইবাদাহকে ব্যাটারি সীমাবদ্ধতা ছাড়া চলতে দিন।';
  @override
  String get obDoneTitle => 'সব প্রস্তুত';
  @override
  String obDoneBody(String city) =>
      '$city-এর নামাজের সময় প্রস্তুত। মাঝে মাঝে অ্যাপ খুললে পরের কয়েক সপ্তাহের '
      'অ্যালার্ট বুক থাকবে।';
  @override
  String get obDoneNoLocation =>
      'সেটিংসে যেকোনো সময় আপনার অবস্থান দিতে পারবেন।';
  @override
  String get obStart => 'শুরু';
  @override
  String get notNow => 'এখন না';
}
