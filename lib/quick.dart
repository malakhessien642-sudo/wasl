import 'package:flutter/material.dart';
import 'favs.dart';
import 'voice.dart';
import 'package:url_launcher/url_launcher.dart';
import 'theme.dart';
import 'util.dart';

/// "حل سريع": free, offline action cards for common problems.
/// Every phone number / link here was read from the official source listed
/// in [QuickCard.source] on [verifiedOn]. Do not add anything unverified.
const verifiedOn = '2026-12-03';

enum ActKind { call, link, maps }

class Act {
  final ActKind kind;
  final String label;
  final String value; // number, url, or maps query
  const Act(this.kind, this.label, this.value);

  Uri get uri {
    switch (kind) {
      case ActKind.call:
        return Uri.parse('tel:$value');
      case ActKind.link:
        return Uri.parse(value);
      case ActKind.maps:
        return Uri.parse(
            'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(value)}');
    }
  }
}

class QuickCard {
  final String id;
  final String title;
  final IconData icon;
  final String keywords; // space separated, matched after normalize()
  final List<String> steps;
  final List<Act> acts;
  final String source;
  final String? note;
  const QuickCard(this.id, this.title, this.icon, this.keywords, this.steps,
      this.acts, this.source,
      {this.note});
}

const _moi = 'https://moi.gov.eg/home/EmergancyNumber';
const _cpa = 'https://cpa.gov.eg/ar-eg/%D8%A3%D8%B1%D9%82%D8%A7%D9%85-%D8%AA%D9%87%D9%85%D9%83';

const quickCards = <QuickCard>[
  QuickCard(
    'emergency',
    'حالة طوارئ (شرطة / إسعاف / حريق)',
    Icons.emergency_outlined,
    'طوارئ نجده شرطه اسعاف حريق حريقه خطر سرقه بلطجه اعتداء حادث انقاذ',
    [
      'اتصل بالرقم المناسب، وقول مكانك بالتفصيل (المحافظة، الشارع، علامة مميزة).',
      'متقفلش المكالمة إلا لما يقولولك.',
    ],
    [
      Act(ActKind.call, 'شرطة النجدة 122', '122'),
      Act(ActKind.call, 'الإسعاف 123', '123'),
      Act(ActKind.call, 'الحماية المدنية (مطافئ) 180', '180'),
      Act(ActKind.maps, 'أقرب قسم شرطة', 'قسم شرطة'),
    ],
    _moi,
    note: 'الإسعاف 123: مأخوذ من مواقع محافظات (الجيزة وكفر الشيخ) الرسمية.',
  ),
  QuickCard(
    'traffic',
    'حادث مروري',
    Icons.car_crash_outlined,
    'حادث تصادم مرور عربيه سياره طريق عربية حوادث',
    [
      'لو فيه مصابين اتصل بالإسعاف الأول.',
      'بلّغ المرور، وفضل في مكان آمن لحد ما يوصلوا.',
    ],
    [
      Act(ActKind.call, 'الإسعاف 123', '123'),
      Act(ActKind.call, 'حوادث المرور 01221110000', '01221110000'),
      Act(ActKind.call, 'شرطة النجدة 122', '122'),
    ],
    _moi,
  ),
  QuickCard(
    'lost_me',
    'أنا تايه / مش عارف أنا فين',
    Icons.my_location,
    'تايه ضايع تاءه مش عارف مكاني طريق اتوهت توهت ضعت',
    [
      'افتح الخريطة وهتلاقي موقعك الحالي (لازم تسمح بالموقع في الموبايل).',
      'ابعت موقعك لحد تثق فيه، أو اسأل أقرب قسم شرطة أو محل.',
      'لو حاسس بخطر اتصل بالنجدة.',
    ],
    [
      Act(ActKind.link, 'افتح الخريطة (موقعي)', 'https://www.google.com/maps'),
      Act(ActKind.maps, 'أقرب قسم شرطة', 'قسم شرطة'),
      Act(ActKind.call, 'شرطة النجدة 122', '122'),
    ],
    _moi,
  ),
  QuickCard(
    'electricity',
    'مشكلة كهرباء (انقطاع / فاتورة / عداد)',
    Icons.bolt_outlined,
    'كهرباء كهربا نور انقطاع قطع عداد فاتوره الكهرباء كهربائي فصل تيار',
    [
      'اتصل بالخط الساخن 121 وقول رقم العداد أو العنوان.',
      'خد رقم الشكوى واحتفظ بيه للمتابعة.',
      'للفاتورة وطلبات الصيانة فيه منصة رسمية موحدة للكهرباء.',
    ],
    [
      Act(ActKind.call, 'الخط الساخن 121', '121'),
      Act(ActKind.link, 'منصة خدمات الكهرباء', 'https://eservices.eehc.gov.eg/'),
    ],
    'https://eehc.gov.eg/CMSEehc/%D8%AA%D9%88%D8%A7%D8%B5%D9%84-%D9%85%D8%B9%D9%86%D8%A7/%D9%87%D8%A7%D8%AA%D9%81/',
    note: 'موقع cpa.gov.eg بيذكر 185 للكهرباء، لكن الشركة القابضة للكهرباء نفسها بتعلن 121.',
  ),
  QuickCard(
    'water',
    'مشكلة مياه أو صرف صحي',
    Icons.water_drop_outlined,
    'مياه ميه المياه صرف صحي مواسير تسريب ضغط انقطاع مجاري طفح',
    [
      'اتصل بالخط الساخن 125 لشكاوى المياه والصرف الصحي.',
      'قول العنوان بالتفصيل وطبيعة المشكلة، وخد رقم الشكوى.',
    ],
    [Act(ActKind.call, 'الخط الساخن 125', '125')],
    'https://www.hcww.com.eg/%d8%a7%d9%84%d8%a3%d8%b3%d8%a6%d9%84%d8%a9-%d8%a7%d9%84%d8%a3%d9%83%d8%ab%d8%b1-%d8%b4%d9%8a%d9%88%d8%b9%d8%a7',
    note: 'المدن الجديدة مش تابعة للشركة القابضة للمياه، وتتبع هيئة المجتمعات العمرانية وأجهزة المدن.',
  ),
  QuickCard(
    'gas',
    'رائحة غاز / تسريب',
    Icons.local_fire_department_outlined,
    'غاز رائحه رائحة تسريب بوتاجاز سخان عداد الغاز انفجار',
    [
      'متستعملش أي مفاتيح كهرباء أو أجهزة كهربائية.',
      'ممنوع الكبريت أو أي لهب.',
      'افتح باب أو شباك للتهوية.',
      'اقفل المحبس العمومي للشقة (جنب عداد الغاز الطبيعي).',
      'اتصل بطوارئ الغاز 129 أو شرطة النجدة.',
    ],
    [
      Act(ActKind.call, 'طوارئ الغاز 129', '129'),
      Act(ActKind.call, 'شرطة النجدة 122', '122'),
    ],
    'https://www.egyptgas.com.eg/StaticPages.aspx?Id=48',
    note: 'الخطوات من إرشادات شركة غاز مصر. الرقم 129 مذكور في موقع تاون جاس وجهاز حماية المستهلك.',
  ),
  QuickCard(
    'telecom',
    'مشكلة موبايل أو إنترنت',
    Icons.signal_cellular_alt,
    'انترنت نت موبايل شبكه شبكة خط باقه باقة فودافون اورنج اتصالات وي رصيد ضعيف',
    [
      'قدّم شكوى لشركتك الأول (خدمة العملاء) وخد رقم الشكوى.',
      'لو متحلتش، قدّم شكوى للجهاز القومي لتنظيم الاتصالات على 155.',
      'للمصرية للاتصالات (WE) رقم 111.',
      'فودافون: 888 من خط فودافون أو 16888 من أي موبايل. أورنج: 110 من خط أورنج أو 16110 من أي خط أرضي.',
    ],
    [
      Act(ActKind.call, 'فودافون 888', '888'),
      Act(ActKind.call, 'أورنج 110', '110'),
      Act(ActKind.call, 'المصرية للاتصالات 111', '111'),
      Act(ActKind.call, 'تنظيم الاتصالات 155', '155'),
    ],
    _cpa,
    note: 'فودافون من web.vodafone.com.eg/ar/call-us-rd وأورنج من orange.eg/ar/help/short-numbers (مقروءين 03-12-2026). رقم اتصالات مصر مش مضاف لأني ملقيتش صفحة رسمية ليه.',
  ),
  QuickCard(
    'consumer',
    'شكوى على منتج أو تاجر (غش / ضمان / استرجاع)',
    Icons.shopping_bag_outlined,
    'منتج سلعه سلعة غش تاجر ضمان استرجاع استبدال فاتوره اسعار نصب محل بضاعة',
    [
      'احتفظ بالفاتورة وصور للمنتج والمشكلة.',
      'اتصل بجهاز حماية المستهلك على 19588.',
    ],
    [Act(ActKind.call, 'حماية المستهلك 19588', '19588')],
    _cpa,
  ),
  QuickCard(
    'pharmacy',
    'دواء / صيدلية',
    Icons.local_pharmacy_outlined,
    'دواء ادويه صيدليه صيدلية علاج مغشوش مهرب',
    [
      'للشكاوى من أدوية مغشوشة أو مهربة أو صيدليات: الخط الساخن 19562.',
      'لو عايز أقرب صيدلية افتح الخريطة.',
    ],
    [
      Act(ActKind.call, 'شكاوى الصيدليات والأدوية 19562', '19562'),
      Act(ActKind.maps, 'أقرب صيدلية', 'صيدلية'),
    ],
    _cpa,
  ),
  QuickCard(
    'health',
    'مستشفى / حالة صحية',
    Icons.local_hospital_outlined,
    'مستشفى دكتور تعب مرض اصابه إصابة مريض وجع طوارئ عيادة',
    [
      'لو الحالة خطر اتصل بالإسعاف 123 فورا.',
      'للاستفسارات والخدمات الصحية الرسمية ادخل على موقع وزارة الصحة والسكان.',
      'لو عايز أقرب مستشفى افتح الخريطة.',
    ],
    [
      Act(ActKind.call, 'الإسعاف 123', '123'),
      Act(ActKind.link, 'موقع وزارة الصحة والسكان', 'https://www.mohp.gov.eg/'),
      Act(ActKind.maps, 'أقرب مستشفى', 'مستشفى'),
    ],
    'https://kfs.gov.eg/directory',
    note: 'الإسعاف 123 من مواقع محافظات. أرقام الخطوط الساخنة لوزارة الصحة مش مضافة لأني ملقيتش تأكيد ليها على موقع الوزارة نفسه. ده إرشاد عام مش استشارة طبية.',
  ),
  QuickCard(
    'child',
    'طفل محتاج حماية أو مساعدة',
    Icons.child_care,
    'طفل اطفال أطفال عنف تحرش تنمر استغلال حماية نجدة الطفل ولد بنت',
    [
      'لو الطفل في خطر فوري اتصل بالشرطة 122 أو الإسعاف 123.',
      'خط نجدة الطفل 16000 تابع للمجلس القومي للطفولة والأمومة.',
    ],
    [
      Act(ActKind.call, 'نجدة الطفل 16000', '16000'),
      Act(ActKind.call, 'شرطة النجدة 122', '122'),
    ],
    'http://www.giza.gov.eg/Boards/Council%20for%20Motherhood/DisProgram.aspx?ID=6',
    note: 'الرقم مأخوذ من صفحة المجلس على موقع محافظة الجيزة، مش من موقع المجلس نفسه. تأكد من الرقم من الموقع الرسمي.',
  ),
  QuickCard(
    'govjobs',
    'وظائف حكومية ومسابقات',
    Icons.work_outline,
    'وظيفه وظيفة شغل عمل توظيف تعيين مسابقه مسابقة حكومي حكومية وظائف',
    [
      'الوظائف والمسابقات الحكومية بتتعلن على بوابة الوظائف الحكومية (الجهاز المركزي للتنظيم والإدارة).',
      'لوظائف القطاع الخاص استخدم قسم الوظائف في WASL لفتح مواقع البحث.',
    ],
    [
      Act(ActKind.link, 'بوابة الوظائف الحكومية', 'https://jobs.caoa.gov.eg/'),
      Act(ActKind.link, 'وزارة العمل', 'https://www.manpower.gov.eg/'),
    ],
    'https://jobs.caoa.gov.eg/',
  ),
  QuickCard(
    'social',
    'مشكلة اجتماعية (أسرة / مسنين / ناس بلا مأوى / دار رعاية)',
    Icons.volunteer_activism_outlined,
    'اجتماعي اجتماعية تضامن مسن مسنين كبار السن بلا مأوى متشرد شحات دار رعاية ايتام يتيم اسره معاش تكافل كرامه اعاقه',
    [
      'للإبلاغ عن شكوى دار رعاية أو حالة طفل أو مسن بلا مأوى: الخط الساخن لوزارة التضامن 16439.',
      'الوزارة بتستقبل الشكاوى على مدار الساعة. بلّغ بالمكان بالتفصيل.',
      'خط "أبناء مصر": 19828.',
    ],
    [
      Act(ActKind.call, 'وزارة التضامن 16439', '16439'),
      Act(ActKind.call, 'خط أبناء مصر 19828', '19828'),
      Act(ActKind.call, 'الشكاوى الحكومية 16528', '16528'),
    ],
    'https://www.moss.gov.eg/ar-eg/Pages/news-details.aspx?nid=3488',
    note: '16439 و16528 من موقع الوزارة، و19828 من digital.moss.gov.eg/ar/services (مقروءين 03-12-2026). الخدمات والأهلية بتتغير، اسأل الوزارة.',
  ),
  QuickCard(
    'environment',
    'مشكلة بيئية (تلوث / مخلفات / حرق قمامة)',
    Icons.eco_outlined,
    'بيئه بيئة بيئي تلوث دخان حرق قمامه زباله مخلفات صرف مصنع ضوضاء هواء نهر نيل',
    [
      'الشكاوى البيئية بتتقدم عن طريق بوابة الشكاوى الحكومية الموحدة shakwa.eg أو الخط الساخن 16528.',
      'اكتب المكان بالتفصيل واوصف المشكلة، وصوّرها لو ينفع، واحتفظ برقم الشكوى.',
      'لو فيه خطر على الناس اتصل بالطوارئ.',
    ],
    [
      Act(ActKind.call, 'الشكاوى الحكومية 16528', '16528'),
      Act(ActKind.link, 'بوابة الشكاوى shakwa.eg', 'https://www.shakwa.eg'),
      Act(ActKind.link, 'جهاز شؤون البيئة', 'https://www.eeaa.gov.eg/'),
    ],
    'https://www.eeaa.gov.eg/Inquiries',
    note: 'من صفحة الشكاوى في موقع جهاز شؤون البيئة (03-12-2026). مفيش رقم خاص بالبيئة وحدها هنا.',
  ),
  QuickCard(
    'education',
    'شكوى أو استفسار تعليم (مدرسة / وزارة التربية والتعليم)',
    Icons.school_outlined,
    'تعليم مدرسة مدرسه مدرس معلم دروس خصوصية امتحان امتحانات طالب طلاب ولي امر وزارة التربية شكوى فصل منهج',
    [
      'لشكاوى أولياء الأمور والطلاب والمعلمين: الخط الساخن لوزارة التربية والتعليم 19126.',
      'ممكن كمان واتساب الوزارة 01207000082 أو الكول سنتر 01207000081.',
      'اكتب في الشكوى اسمك ثلاثي ورقمك القومي ورقم تليفونك.',
    ],
    [
      Act(ActKind.call, 'خط التربية والتعليم 19126', '19126'),
      Act(ActKind.call, 'الكول سنتر 01207000081', '01207000081'),
      Act(ActKind.link, 'صفحة الشكاوى', 'https://moe.gov.eg/ar/complaints'),
    ],
    'https://moe.gov.eg/ar/complaints',
  ),
  QuickCard(
    'students',
    'طالب: نتيجة / تنسيق / مصادر مذاكرة',
    Icons.menu_book_outlined,
    'نتيجه نتيجة ثانوية ثانويه عامة تنسيق جامعه جامعة كلية قبول تسجيل رغبات بنك المعرفة مذاكره مصادر دراسه منحه منح جامعات',
    [
      'نتيجة الثانوية العامة: بوابة وزارة التربية والتعليم.',
      'التنسيق وتسجيل الرغبات: موقع مكتب تنسيق القبول بالجامعات (الموقع الرسمي الوحيد tansik.digital.gov.eg، تليفون 15999). احذر من أي صفحات تانية.',
      'مصادر دراسة مجانية: بنك المعرفة المصري. وللتعرف على الجامعات في مصر: تطبيق وموقع "ادرس في مصر".',
    ],
    [
      Act(ActKind.link, 'نتيجة الثانوية العامة', 'https://g12.emis.gov.eg/'),
      Act(ActKind.link, 'التنسيق الإلكتروني', 'https://tansik.digital.gov.eg/TansikResults/'),
      Act(ActKind.call, 'مكتب التنسيق 15999', '15999'),
      Act(ActKind.link, 'بنك المعرفة المصري', 'https://study.moe.gov.eg/'),
      Act(ActKind.link, 'ادرس في مصر', 'https://admission.study-in-egypt.gov.eg/'),
    ],
    'https://tansik.digital.gov.eg/TansikResults/',
    note: 'المواعيد والنتايج والمنح بتتغير: اتأكد من الموقع الرسمي. معنديش مصدر رسمي مؤكد للمنح الدراسية للمصريين فمش مضافة.',
  ),
  QuickCard(
    'bread',
    'شكوى خبز أو سلع تموينية',
    Icons.bakery_dining_outlined,
    'خبز عيش تموين بطاقه بطاقة تموينية مخبز سلع',
    ['الخط الساخن لشكاوى الخبز والسلع التموينية: 19280.'],
    [Act(ActKind.call, 'تموين 19280', '19280')],
    _cpa,
  ),
  QuickCard(
    'bank',
    'مشكلة مع بنك (كارت / حساب / خصم)',
    Icons.account_balance_outlined,
    'بنك كارت فيزا حساب فلوس تحويل خصم صراف atm ماكينه بطاقة بنكية',
    [
      'قدّم شكوى للبنك نفسه (فرع، موقع، مركز اتصال، أو وحدة حماية حقوق العملاء) وخد الرقم المرجعي للشكوى.',
      'البنك لازم يرد في خلال ١٥ يوم عمل.',
      'لو مردش أو مقتنعتش بالرد، ممكن تصعّد للبنك المركزي المصري ومعاك الرقم المرجعي.',
      'متكتبش رقم الكارت في نص الشكوى.',
    ],
    [
      Act(ActKind.link, 'تقديم شكوى للبنك المركزي',
          'https://www.cbe.org.eg/ar/consumer-protection/submit-a-complaint'),
    ],
    'https://www.cbe.org.eg/ar/consumer-protection/submit-a-complaint',
    note: 'رقم خدمة عملاء كل بنك على موقعه الرسمي. مفيش رقم للبنك المركزي مضاف لأني ما أكدتوش.',
  ),
  QuickCard(
    'id_lost',
    'ضاعت أو اتلفت بطاقة الرقم القومي أو وثيقة',
    Icons.badge_outlined,
    'بطاقه بطاقة رقم قومي ضاعت فقدت ضايعة تالفة بدل فاقد شهاده ميلاد وثيقه سجل مدني قيد',
    [
      'الخدمة اسمها "بدل فاقد" أو "بدل تالف" على موقع الأحوال المدنية بوزارة الداخلية.',
      'للاستفسار عن الأوراق والرسوم اتصل بالأحوال المدنية 16582.',
      'لو عايز أقرب سجل مدني افتح الخريطة.',
    ],
    [
      Act(ActKind.link, 'موقع الأحوال المدنية', 'https://cso.moi.gov.eg'),
      Act(ActKind.call, 'استفسارات الأحوال المدنية 16582', '16582'),
      Act(ActKind.call, 'خدمات فورية 15340', '15340'),
      Act(ActKind.maps, 'أقرب سجل مدني', 'سجل مدني'),
    ],
    'https://www.moi.gov.eg/home/directoryservices',
    note: 'مفيش رسوم أو مستندات مكتوبة هنا لأني ما قرأتهاش من الموقع الرسمي. اتأكد منه.',
  ),
  QuickCard(
    'passport',
    'جواز السفر',
    Icons.flight_takeoff,
    'جواز سفر جوازات باسبور تجديد سفر',
    ['للاستفسار اتصل بمصلحة الجوازات على الرقمين المعلنين.'],
    [
      Act(ActKind.call, 'الجوازات 0227956302', '0227956302'),
      Act(ActKind.call, 'الجوازات 0227956303', '0227956303'),
    ],
    _moi,
  ),
  QuickCard(
    'gov_complaint',
    'شكوى من خدمة حكومية أو موظف',
    Icons.account_balance_outlined,
    'شكوى حكومه حكومية موظف مصلحه مصلحة مستشفى حكومي رشوه فساد تجاهل روتين',
    [
      'قدّم شكوى لمنظومة الشكاوى الحكومية الموحدة بمجلس الوزراء على 16528.',
      'اكتب اسم الجهة والمكان والتاريخ بالتفصيل واحتفظ برقم الشكوى.',
    ],
    [Act(ActKind.call, 'الشكاوى الحكومية 16528', '16528')],
    'https://www.moss.gov.eg/%D8%AA%D9%88%D8%A7%D8%B5%D9%84-%D9%85%D8%B9%D9%86%D8%A7/',
    note: 'الرقم مؤكد من موقعين حكوميين رسميين (وزارة التضامن الاجتماعي وموقع capw.gov.eg)، مش من موقع مجلس الوزراء مباشرة.',
  ),
  QuickCard(
    'women',
    'عنف أو تحرش أو تهديد',
    Icons.volunteer_activism_outlined,
    'عنف تحرش تهديد ضرب اعتداء زوج ابتزاز مضايقه مضايقة امرأة بنت سيده',
    [
      'لو انتي في خطر دلوقتي اتصلي بالنجدة 122.',
      'مكتب شكاوى المرأة (المجلس القومي للمرأة) بيقدم مشورة قانونية واجتماعية من ٩ ص لـ ٩ م يوميا على 15115.',
    ],
    [
      Act(ActKind.call, 'شرطة النجدة 122', '122'),
      Act(ActKind.call, 'مكتب شكاوى المرأة 15115', '15115'),
    ],
    'https://ncw.gov.eg/Page/385/',
  ),
  QuickCard(
    'cyber',
    'ابتزاز أو نصب أو اختراق أونلاين',
    Icons.shield_outlined,
    'ابتزاز نصب اختراق حساب اونلاين انترنت فيسبوك هكر احتيال صور تهديد اكاونت',
    [
      'احتفظ بالأدلة (صور شاشة، روابط، أرقام) ومتحذفش حاجة.',
      'بلّغ مكافحة جرائم تقنية المعلومات على 108.',
    ],
    [Act(ActKind.call, 'جرائم المعلومات 108', '108')],
    _moi,
  ),
  QuickCard(
    'metro',
    'مشكلة في مترو القاهرة',
    Icons.subway_outlined,
    'مترو القاهره القاهرة محطه محطة قطار تذكره تذكرة مفقودات',
    ['شكاوى المترو (القاهرة): 16048 أو 25748353 (02).'],
    [
      Act(ActKind.call, 'مترو القاهرة 16048', '16048'),
      Act(ActKind.call, 'مترو القاهرة 25748353', '0225748353'),
    ],
    'https://cairometro.gov.eg/problems',
  ),
  QuickCard(
    'tourist',
    'مشكلة سائح',
    Icons.luggage_outlined,
    'سائح سياحه سياحة سياح اجنبي tourist شرطه السياحة',
    ['شرطة السياحة: 126.'],
    [Act(ActKind.call, 'شرطة السياحة 126', '126')],
    _cpa,
  ),
  QuickCard(
    'repair',
    'عطل أجهزة منزلية أو صيانة',
    Icons.build_outlined,
    'غسالة تلاجة ثلاجة تكييف سباك كهربائي صيانة عطل بوتاجاز سخان اصلاح تصليح عطل',
    [
      'مفيش جهة رسمية موحدة لده. دوّر على مراكز صيانة قريبة وشوف التقييمات.',
      'لو الجهاز في الضمان ارجع لوكيل الشركة الأول، واحتفظ بالفاتورة.',
      'لو التاجر رفض الضمان، شكوى حماية المستهلك 19588.',
    ],
    [
      Act(ActKind.maps, 'مراكز صيانة قريبة', 'مركز صيانة أجهزة منزلية'),
      Act(ActKind.maps, 'سباك قريب', 'سباك'),
      Act(ActKind.call, 'حماية المستهلك 19588', '19588'),
    ],
    _cpa,
    note: 'نتائج الخريطة مش توصية، اختار بنفسك.',
  ),
  QuickCard(
    'nearby',
    'عايز حاجة قريبة مني',
    Icons.near_me_outlined,
    'قريب قريبة اقرب أقرب محطه بنزين بنزين صراف atm فرع مطعم مسجد كنيسه موقف',
    ['اختار اللي محتاجه وهتفتح الخريطة على نتائج قريبة من موقعك.'],
    [
      Act(ActKind.maps, 'صراف آلي', 'صراف آلي'),
      Act(ActKind.maps, 'محطة بنزين', 'محطة بنزين'),
      Act(ActKind.maps, 'فرع بنك', 'بنك'),
      Act(ActKind.maps, 'موقف مواصلات', 'موقف'),
    ],
    'https://www.google.com/maps',
    note: 'الخرائط من Google Maps، والنتائج بتعتمد على موقعك.',
  ),
];

class QMatch {
  final QuickCard card;
  final int hits;
  QMatch(this.card, this.hits);
}

List<QMatch> matchQuick(String text, {int max = 3}) {
  final q = tokens(text);
  if (q.isEmpty) return [];
  final out = <QMatch>[];
  for (final c in quickCards) {
    final k = tokens(c.keywords).toSet();
    final t = tokens(c.title).toSet();
    var h = 0;
    for (final w in q) {
      if (k.contains(w) || t.contains(w)) h++;
    }
    if (h > 0) out.add(QMatch(c, h));
  }
  out.sort((a, b) => b.hits.compareTo(a.hits));
  return out.length > max ? out.sublist(0, max) : out;
}

Future<void> runAct(BuildContext context, Act a) async {
  try {
    final ok = await launchUrl(a.uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) toast(context, 'مقدرتش أفتح ده من جهازك');
  } catch (_) {
    if (context.mounted) toast(context, 'مقدرتش أفتح ده من جهازك');
  }
}

class QuickCardView extends StatelessWidget {
  final QuickCard c;
  final bool initiallyOpen;
  const QuickCardView(this.c, {super.key, this.initiallyOpen = true});
  @override
  Widget build(BuildContext context) {
    final host = Uri.parse(c.source).host;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Panel(
        border: C.amber.withOpacity(.55),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                  color: C.amber.withOpacity(.15), borderRadius: BorderRadius.circular(12)),
              child: Icon(c.icon, color: C.amber),
            ),
            const SizedBox(width: 12),
            Expanded(
                child: Text(c.title,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
            ShareBtn('${c.title}\n${[for (var i = 0; i < c.steps.length; i++) '${i + 1}. ${c.steps[i]}'].join('\n')}\n${c.acts.map((a) => a.label).join(' · ')}\nالمصدر: ${c.source}'),
            FavStar('q:${c.id}'),
          ]),
          const SizedBox(height: 10),
          for (var i = 0; i < c.steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${i + 1}. ', style: const TextStyle(color: C.blue2, fontWeight: FontWeight.w700)),
                Expanded(child: Text(c.steps[i], style: const TextStyle(height: 1.6))),
              ]),
            ),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final a in c.acts)
              FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: a.kind == ActKind.call ? C.green.withOpacity(.9) : C.blue,
                    foregroundColor: a.kind == ActKind.call ? C.bg : Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22))),
                onPressed: () => runAct(context, a),
                icon: Icon(
                    a.kind == ActKind.call
                        ? Icons.call
                        : (a.kind == ActKind.maps ? Icons.map_outlined : Icons.open_in_new),
                    size: 18),
                label: Text(a.label),
              ),
          ]),
          if (c.note != null) ...[
            const SizedBox(height: 8),
            Text(c.note!, style: const TextStyle(color: C.sub, fontSize: 12, height: 1.5)),
          ],
          const SizedBox(height: 8),
          InkWell(
            onTap: () => runAct(context, Act(ActKind.link, '', c.source)),
            child: Text('المصدر: $host · آخر تحقق: $verifiedOn · تأكد من الرقم من الموقع الرسمي',
                style: const TextStyle(color: C.blue2, fontSize: 11, height: 1.5)),
          ),
        ]),
      ),
    );
  }
}

const quickDisclaimer =
    'بيغطي المشاكل الشائعة المدرجة هنا بس، مش كل المشاكل. دي إرشادات استرشادية من مصادر رسمية، ومش بديل عن الجهة المسؤولة.';

class QuickScreen extends StatefulWidget {
  final String initialQuery;
  const QuickScreen({super.key, this.initialQuery = ''});
  @override
  State<QuickScreen> createState() => _QuickState();
}

class _QuickState extends State<QuickScreen> {
  late final ctl = TextEditingController(text: widget.initialQuery);
  @override
  Widget build(BuildContext context) {
    final q = ctl.text.trim();
    final list = q.isEmpty ? quickCards.toList() : matchQuick(q, max: 8).map((m) => m.card).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('حل سريع')),
      body: Bg(
        child: SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 24), children: [
            VoiceSearchField(
                controller: ctl,
                onChanged: (_) => setState(() {}),
                hint: 'اكتب مشكلتك: كهرباء، ضاعت بطاقتي، تايه...'),
            const SizedBox(height: 8),
            const Chip2('إرشادات استرشادية', C.amber),
            const SizedBox(height: 6),
            const Text(quickDisclaimer, style: TextStyle(color: C.sub, fontSize: 12, height: 1.6)),
            const SizedBox(height: 12),
            if (list.isEmpty)
              const Empty(Icons.search_off, 'مفيش حل سريع مطابق. جرب كلمات تانية، أو ضيف مشكلتك والمجتمع هيساعد.'),
            for (final c in list) QuickCardView(c),
          ]),
        ),
      ),
    );
  }
}

/// Emergency strip shown at the top of Home. Numbers verified 2026-12-03,
/// sources: moi.gov.eg (122, 180), governorate sites (123), towngas.com.eg (129),
/// eehc.gov.eg (121), hcww.com.eg (125).
class EmergencyStrip extends StatelessWidget {
  const EmergencyStrip({super.key});
  static const items = [
    ['شرطة النجدة', '122', Icons.local_police_outlined],
    ['إسعاف', '123', Icons.medical_services_outlined],
    ['مطافئ', '180', Icons.local_fire_department_outlined],
    ['غاز', '129', Icons.gas_meter_outlined],
    ['كهرباء', '121', Icons.bolt_outlined],
    ['مياه', '125', Icons.water_drop_outlined],
  ];
  @override
  Widget build(BuildContext context) => Panel(
        border: C.red.withOpacity(.7),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.emergency, color: C.red, size: 20),
            const SizedBox(width: 8),
            const Text('أرقام الطوارئ', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const Spacer(),
            GestureDetector(
              onTap: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const QuickScreen(initialQuery: 'طوارئ'))),
              child: const Text('التفاصيل', style: TextStyle(color: C.blue2, fontSize: 12)),
            ),
          ]),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.3,
            children: [
              for (final e in items)
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => runAct(context, Act(ActKind.call, e[0] as String, e[1] as String)),
                  child: Container(
                    decoration: BoxDecoration(
                        color: C.red.withOpacity(.14), borderRadius: BorderRadius.circular(12)),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(e[2] as IconData, size: 16, color: C.red),
                      const SizedBox(width: 5),
                      Text('${e[0]} ${e[1]}',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                    ]),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          const Text('الضغط بيفتح الاتصال على تليفونك. أرقام من مصادر رسمية، تأكد من الرقم من الموقع الرسمي.',
              style: TextStyle(color: C.sub, fontSize: 11)),
        ]),
      );
}
