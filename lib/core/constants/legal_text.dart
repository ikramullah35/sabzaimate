/// Terms and Privacy Policy, shown in the app in English or Urdu.
///
/// These describe what the app really does. Update them together with any
/// change to what is stored or sent.
abstract final class LegalText {
  static const String updated = '16 December 2026';

  static const List<(String, String)> privacyEn = [
    ('What we store', 'Your name, email address and phone number, your shop details, and the records you enter: customers, suppliers, sales, udhar, payments, purchases, expenses, waste, prices and stock, including any photos you add.'),
    ('Where it is stored', 'Records are kept on your phone and, when you are online, in your private space in Google Firebase, so they reach your other phones. Only your own signed-in account can open them.'),
    ('Signing in', 'Google Firebase checks your email and password, or your Google account. SabziMate never sees your Google password.'),
    ('Voice commands', 'When you tap the microphone, your phone\'s speech service turns speech into text; it may use the internet. If you add your own Gemini key in Settings, that text is also sent to Google Gemini. Without a key it is understood on your phone.'),
    ('Your customers', 'You decide which customer details to save. Please save only what you need, and tell customers if they ask.'),
    ('Sharing', 'We do not sell your data or show advertisements. WhatsApp messages are sent only when you choose to send them.'),
    ('Deleting data', 'You can delete single records, or all records under Settings, Cloud, backup & data. A marker without any content stays in the cloud so that your other phones delete the record too. To close your account, contact us through the app\'s store page.'),
  ];

  static const List<(String, String)> privacyUr = [
    ('ہم کیا محفوظ کرتے ہیں', 'آپ کا نام، ای میل اور فون نمبر، دکان کی تفصیل، اور آپ کے درج کیے ہوئے ریکارڈ: کسٹمر، سپلائر، فروخت، ادھار، ادائیگی، خریداری، اخراجات، ویسٹ، قیمتیں اور سٹاک، اور آپ کی شامل کی ہوئی تصویریں۔'),
    ('کہاں محفوظ ہوتا ہے', 'ریکارڈ آپ کے فون پر رہتے ہیں، اور انٹرنیٹ ہونے پر گوگل فائربیس میں آپ کی نجی جگہ پر بھی، تاکہ آپ کے دوسرے فون تک پہنچ سکیں۔ انہیں صرف آپ کا لاگ اِن اکاؤنٹ کھول سکتا ہے۔'),
    ('لاگ اِن', 'آپ کا ای میل اور پاس ورڈ، یا گوگل اکاؤنٹ، گوگل فائربیس چیک کرتا ہے۔ سبزی میٹ آپ کا گوگل پاس ورڈ کبھی نہیں دیکھتا۔'),
    ('آواز سے کمانڈ', 'مائیک دبانے پر آپ کے فون کی اسپیچ سروس آواز کو لکھائی میں بدلتی ہے؛ یہ انٹرنیٹ استعمال کر سکتی ہے۔ اگر آپ سیٹنگز میں اپنی جیمنی کی شامل کریں تو یہ لکھائی گوگل جیمنی کو بھی بھیجی جاتی ہے۔ کی کے بغیر یہ آپ کے فون پر ہی سمجھی جاتی ہے۔'),
    ('آپ کے کسٹمر', 'کسٹمر کی کون سی تفصیل محفوظ کرنی ہے، یہ آپ کا فیصلہ ہے۔ صرف ضروری معلومات محفوظ کریں، اور کسٹمر پوچھے تو اسے بتائیں۔'),
    ('معلومات دینا', 'ہم آپ کا ڈیٹا نہیں بیچتے اور اشتہار نہیں دکھاتے۔ واٹس ایپ پیغام صرف آپ کی مرضی سے بھیجا جاتا ہے۔'),
    ('ڈیٹا مٹانا', 'آپ ایک ایک ریکارڈ، یا سیٹنگز میں کلاؤڈ، بیک اپ اور ڈیٹا سے تمام ریکارڈ مٹا سکتے ہیں۔ کلاؤڈ میں صرف ایک خالی نشان رہتا ہے تاکہ آپ کے دوسرے فون بھی وہ ریکارڈ مٹا دیں۔ اکاؤنٹ بند کرنے کے لیے ایپ کے سٹور پیج سے رابطہ کریں۔'),
  ];

  static const List<(String, String)> termsEn = [
    ('Using SabziMate', 'SabziMate helps you keep the daily records of your shop. You may use it for your own business. Keep your password safe; you are responsible for what is done in your account.'),
    ('Your records', 'Your records belong to you. You are responsible for entering them correctly and for having the right to save your customers\' details.'),
    ('Figures are estimates', 'Profit, balances and reports are worked out from what you enter. They are not accounting, tax or legal advice. Check important amounts before you act on them.'),
    ('Voice commands', 'Speech can be misunderstood. Always check the form before you save it.'),
    ('Availability', 'The app works without internet, but syncing needs a connection and depends on Google services. Keep a backup of important records.'),
    ('Responsibility', 'The app is provided as it is. As far as the law allows, we are not responsible for losses caused by wrong entries, lost phones or interrupted services.'),
    ('Changes', 'These terms may change when the app changes. The date above shows the latest version.'),
  ];

  static const List<(String, String)> termsUr = [
    ('سبزی میٹ کا استعمال', 'سبزی میٹ آپ کی دکان کا روزانہ حساب رکھنے میں مدد کرتا ہے۔ آپ اسے اپنے کاروبار کے لیے استعمال کر سکتے ہیں۔ اپنا پاس ورڈ محفوظ رکھیں؛ آپ کے اکاؤنٹ میں ہونے والے کام کی ذمہ داری آپ کی ہے۔'),
    ('آپ کے ریکارڈ', 'ریکارڈ آپ کی ملکیت ہیں۔ انہیں درست لکھنا اور کسٹمر کی تفصیل محفوظ کرنے کی اجازت لینا آپ کی ذمہ داری ہے۔'),
    ('اعداد اندازہ ہیں', 'منافع، بقایا اور رپورٹ آپ کے اندراج سے نکالی جاتی ہیں۔ یہ اکاؤنٹنگ، ٹیکس یا قانونی مشورہ نہیں۔ اہم رقم پر عمل سے پہلے اسے چیک کریں۔'),
    ('آواز سے کمانڈ', 'آواز سمجھنے میں غلطی ہو سکتی ہے۔ محفوظ کرنے سے پہلے فارم ضرور دیکھیں۔'),
    ('دستیابی', 'ایپ انٹرنیٹ کے بغیر چلتی ہے، لیکن سِنک کے لیے انٹرنیٹ اور گوگل کی سروس ضروری ہے۔ اہم ریکارڈ کا بیک اپ رکھیں۔'),
    ('ذمہ داری', 'ایپ جیسی ہے ویسی ہی فراہم کی جاتی ہے۔ قانون کی اجازت کی حد تک، غلط اندراج، فون گم ہونے یا سروس رکنے سے ہونے والے نقصان کے ہم ذمہ دار نہیں۔'),
    ('تبدیلی', 'ایپ بدلنے پر یہ شرائط بدل سکتی ہیں۔ اوپر کی تاریخ تازہ ترین ورژن کی ہے۔'),
  ];
}
