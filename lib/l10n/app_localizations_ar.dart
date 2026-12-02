// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'Bible AI';

  @override
  String get home => 'الرئيسية';

  @override
  String get bible => 'الكتاب المقدس';

  @override
  String get assistant => 'اسأل الذكاء الاصطناعي';

  @override
  String get plans => 'الخطط';

  @override
  String get search => 'بحث';

  @override
  String get searchHint => 'ابحث عن كلمات أو عبارات';

  @override
  String get searchInstructions =>
      'ابحث عن كلمات أو عبارات في ترجمة الكتاب المقدس المحددة.';

  @override
  String get searchNoResults => 'لم يتم العثور على آيات مطابقة.';

  @override
  String get profile => 'الملف الشخصي';

  @override
  String get verseOfTheDay => 'آية اليوم';

  @override
  String get continueReading => 'متابعة القراءة';

  @override
  String get askAnything => 'اسأل أي شيء عن الكتاب المقدس';

  @override
  String get welcome => 'قليل من الوقت في الكلمة يمكن أن يغير يومك كله.';

  @override
  String get loading => 'جارٍ التحميل…';

  @override
  String get signIn => 'تسجيل الدخول';

  @override
  String get linkLocalData =>
      'ربط البيانات المحلية على هذا الجهاز بهذا الحساب دون دمجها';

  @override
  String get cloudAccountUnavailable =>
      'الحسابات السحابية غير متاحة. تظل الميزات المحلية متاحة على هذا الجهاز.';

  @override
  String get exportData => 'تصدير بياناتي';

  @override
  String get exportCopied => 'تم نسخ التصدير الخاص إلى الحافظة.';

  @override
  String get deleteData => 'حذف بياناتي';

  @override
  String get deleteDataConfirm =>
      'سيتم حذف البيانات الخاصة على هذا الجهاز فورًا. يظل حذف السحابة، إن كان الحساب مرتبطًا، معلقًا حتى يؤكده الخادم.';

  @override
  String get localDataDeleted => 'تم حذف البيانات الخاصة المحلية.';

  @override
  String get cloudDeletionPending =>
      'حُذفت البيانات المحلية؛ وما زال حذف السحابة بانتظار تأكيد الخادم.';

  @override
  String get cloudDeletionConfirmed => 'أكد الخادم حذف الحساب السحابي.';

  @override
  String get cloudSync => 'مزامنة السحابة';

  @override
  String get cloudSyncLocalOnly =>
      'محلي فقط. السحابة اختيارية؛ وتبقى بياناتك على هذا الجهاز.';

  @override
  String syncSummary(int count, int conflicts) {
    return '$count معلقة · $conflicts تعارضات تحتاج إلى اختيار';
  }

  @override
  String get syncFailed => 'تحتاج محاولة المزامنة الأخيرة إلى إعادة المحاولة.';

  @override
  String get retrySync => 'إعادة محاولة المزامنة';

  @override
  String get keepLocalVersion => 'الاحتفاظ بنسخة هذا الجهاز';

  @override
  String get useCloudVersion => 'استخدام نسخة السحابة';

  @override
  String get resolveSyncConflict => 'اختر النسخة التي تريد الاحتفاظ بها';

  @override
  String get email => 'البريد الإلكتروني';

  @override
  String get password => 'كلمة المرور';

  @override
  String get signInWithGoogle => 'المتابعة باستخدام Google';

  @override
  String get signInWithApple => 'المتابعة باستخدام Apple';

  @override
  String get createAccount => 'إنشاء حساب';

  @override
  String get books => 'الأسفار';

  @override
  String get translationVersion => 'ترجمة الكتاب المقدس';

  @override
  String get searchBible => 'البحث في الكتاب المقدس';

  @override
  String get savedVerses => 'الآيات المحفوظة';

  @override
  String get highlights => 'التظليلات';

  @override
  String get notes => 'الملاحظات';

  @override
  String get noVerses =>
      'لم يتم العثور على آيات. تحقق من إعداد محتوى الكتاب المقدس.';

  @override
  String get noTranslations =>
      'لا توجد طبعة من الكتاب المقدس مثبتة للقراءة دون اتصال.';

  @override
  String get sendQuestion => 'إرسال السؤال';

  @override
  String get questionHint => 'ما الذي تريد فهمه؟';

  @override
  String get readingPlans => 'خطط القراءة';

  @override
  String get noOfflinePlans =>
      'لا توجد خطط قراءة دون اتصال متاحة على هذا الجهاز.';

  @override
  String days(int count) {
    return '$count أيام';
  }

  @override
  String get startPlan => 'ابدأ الخطة';

  @override
  String completeDay(int day) {
    return 'أكمل اليوم $day';
  }

  @override
  String get profileStats => 'رحلة القراءة';

  @override
  String get streak => 'أيام متتالية';

  @override
  String get language => 'اللغة';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get enableNotifications => 'تفعيل الإشعارات';

  @override
  String get setupTitle => 'يلزم إعداد Firebase';

  @override
  String get setupDescription =>
      'أضف ملفات إعداد Firebase لنظامي Android وiOS، ثم أعد تشغيل التطبيق.';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get error => 'حدث خطأ ما';

  @override
  String get noteHint => 'أضف ملاحظة شخصية';

  @override
  String get readerSettings => 'إعدادات القراءة';

  @override
  String get compareTranslations => 'مقارنة الترجمات';

  @override
  String get comparisonTranslation => 'الترجمة الثانية';

  @override
  String get readerFontSize => 'حجم نص الكتاب المقدس';

  @override
  String get readerLineHeight => 'تباعد الأسطر';

  @override
  String get readerMargins => 'هوامش الصفحة';

  @override
  String get readerNightMode => 'القراءة الليلية';

  @override
  String get darkMode => 'الوضع الداكن';

  @override
  String get selectVerses => 'تحديد الآيات';

  @override
  String get bookmark => 'إشارة مرجعية';

  @override
  String get highlightColor => 'لون التظليل';

  @override
  String get copy => 'نسخ';

  @override
  String get share => 'مشاركة';

  @override
  String get edit => 'تعديل';

  @override
  String get delete => 'حذف';

  @override
  String get changeColor => 'تغيير اللون';

  @override
  String get noComparisonTranslation =>
      'ثبّت طبعة أخرى من الكتاب المقدس لمقارنة الترجمات.';

  @override
  String get verseCopied => 'تم نسخ المقطع إلى الحافظة.';
}
