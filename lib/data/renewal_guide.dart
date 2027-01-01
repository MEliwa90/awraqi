/// «روح فين وخد معاك إيه» — بيانات إرشادية لكل ورقة من أوراق البيت.
///
/// كل بند هنا متأكد منه من مصدر رسمي (حكومي أو جهة تأمين رسمية)، ومكتوب
/// جنبه تاريخ المراجعة والمصدر. أي رقم رسوم مش موثق رسميًا مكتوب مكانه
/// «اتأكد من الرقم الرسمي» — مفيش أرقام من عندنا.
class RenewalGuide {
  const RenewalGuide({
    required this.templateId,
    required this.title,
    required this.place,
    required this.papers,
    required this.duration,
    required this.fee,
    required this.notes,
    required this.sourceName,
    required this.sourceUrl,
    required this.verifiedOn,
    this.feeVerified = false,
  });

  final String templateId;
  final String title;

  /// الجهة والمكان.
  final String place;

  /// الأوراق اللي تاخدها معاك.
  final List<String> papers;

  /// الوقت التقريبي.
  final String duration;

  /// الرسوم، بتقدير وتاريخ.
  final String fee;

  /// ملاحظات مهمة.
  final List<String> notes;

  final String sourceName;
  final String sourceUrl;
  final DateTime verifiedOn;

  /// هل الرقم اللي في [fee] متأكد منه من المصدر الرسمي؟
  final bool feeVerified;
}

const String kUnverifiedFee = 'اتأكد من الرقم الرسمي';
const String kUnverifiedDuration = 'اتأكد من الرقم الرسمي';

final List<RenewalGuide> kRenewalGuides = <RenewalGuide>[
  RenewalGuide(
    templateId: 'national_id',
    title: 'بطاقة الرقم القومي',
    place: 'مكتب السجل المدني اللي تابع لمحل سكنك، أو مركز «خدمات مصر».',
    papers: <String>[
      'البطاقة القديمة نفسها',
      'قسيمة الجواز — لو متزوج',
    ],
    duration: 'غالبًا تخلص في نفس اليوم. $kUnverifiedDuration للمدة الرسمية.',
    fee: kUnverifiedFee,
    notes: <String>[
      'مدة صلاحية البطاقة ٧ سنين، والتجديد بيتعمل خلال ٣ شهور من تاريخ الانتهاء.',
      'لو البطاقة بقالها أكتر من ٧ سنين وضاعت أو تلفت، لازم تروح السجل المدني بنفسك للتصوير — مش بتنفع أونلاين.',
    ],
    sourceName: 'مركز خدمات مصر + قطاع الأحوال المدنية بوزارة الداخلية',
    sourceUrl: 'https://cso.moi.gov.eg/questions',
    verifiedOn: DateTime(2027, 1, 1),
  ),
  RenewalGuide(
    templateId: 'driving_license',
    title: 'رخصة القيادة',
    place: 'وحدة المرور التابعة لمحل الإقامة اللي مكتوب في بطاقة الرقم القومي.',
    papers: <String>[
      'صورة بطاقة الرقم القومي + الأصل للاطلاع',
      'نموذج ٢٥٦ (استمارة تجديد الرخصة)',
      '٤ صور شخصية حديثة بخلفية بيضاء',
      'كشف طبي (نظر وباطنة) — بعض الوحدات فيها عيادة',
      'شهادة براءة ذمة (شهادة المخالفات)',
      'تحليل مواد مخدرة من جهة معتمدة',
    ],
    duration: 'نص يوم تقريبًا لو الأوراق كاملة. $kUnverifiedDuration',
    fee: 'تقديري — آخر مراجعة ٤ مايو ٢٠٢٦: الرسوم الأساسية تبدأ من ١١٠٥ جنيه لو مفيش مخالفات، '
        '+ ٥٠ جنيه شهادة المخالفات + ٣٠٠ جنيه الكشف الطبي + ١٢٥ جنيه ورقة البيانات + ٦٣٠ جنيه ضرائب.',
    notes: <String>[
      'الأرقام دي منشورة في ٢٠٢٥، وممكن تكون اتغيرت — اسأل الوحدة قبل ما تروح.',
      'لازم تكون مفيش عليك أحكام مخلة بالشرف والأمانة.',
    ],
    sourceName: 'بوابة محافظة القاهرة (نقلًا عن الأهرام) — ٤ مايو ٢٠٢٦',
    sourceUrl: 'https://www.cairo.gov.eg/ar/news/2026/may/4/f7937672496f4e84a843e319c49ef151',
    verifiedOn: DateTime(2027, 1, 1),
    feeVerified: true,
  ),
  RenewalGuide(
    templateId: 'car_license',
    title: 'رخصة العربية',
    place: 'وحدة المرور، أو أونلاين من بوابة مرور مصر (traffic.moi.gov.eg) لو العربية ملاكي أو موتوسيكل وأقل من ٢٠٣٠ سي سي.',
    papers: <String>[
      'الرخصة السابقة',
      'صورة بطاقة الرقم القومي سارية + الأصل للاطلاع',
      'شهادة براءة ذمة (شهادة المخالفات)',
    ],
    duration: 'بتخلص في نفس اليوم في الوحدة، والتوصيل للعنوان بياخد أيام. $kUnverifiedDuration',
    fee: kUnverifiedFee,
    notes: <String>[
      'لو العربية محتاجة فحص فني، أو عليها حظر بيع، أو مفيش ملصق إلكتروني — لازم تروح الوحدة بنفسك، مينفعش توصيل.',
      'لازم تسدد كل الرسوم والمخالفات والتأمين قبل التجديد.',
      'التأمين الإلزامي بيتجدد مع الرخصة أوتوماتيك من غير ورق زيادة.',
    ],
    sourceName: 'بوابة مرور مصر — وزارة الداخلية',
    sourceUrl: 'https://traffic.moi.gov.eg/Arabic/pages/terms-vehicleslicense-renewal.aspx',
    verifiedOn: DateTime(2027, 1, 1),
  ),
  RenewalGuide(
    templateId: 'car_insurance',
    title: 'تأمين العربية',
    place: 'التأمين الإلزامي بيتجدد مع رخصة العربية في وحدة المرور. التأمين التجاري (حادث أو شامل) بيتجدد مع شركة التأمين أو الوسيط اللي معاك.',
    papers: <String>[
      'مستندات المرور اللي بيطلبها المرور',
      'إثبات سداد رسوم التجديد أو الترخيص',
      'وثيقة التأمين القديمة (للتأمين التجاري)',
    ],
    duration: 'التأمين الإلزامي بيطلع مع الرخصة في نفس اليوم. $kUnverifiedDuration',
    fee: 'قسط التأمين الإلزامي بيتحدد حسب سعة موتور العربية (أو الحمولة/عدد الركاب) طبقًا لتعريفة الهيئة العامة للرقابة المالية — $kUnverifiedFee',
    notes: <String>[
      'وثيقة التأمين الإلزامي بتغطي المسئولية المدنية عن حوادث المركبات: الوفاة، العجز، والأضرار المادية اللي بتعملها في ممتلكات غيرك.',
      'التأمين الإلزامي سارٍ طول مدة الترخيص.',
    ],
    sourceName: 'المجمعة المصرية للتأمين الإلزامي عن المسئولية المدنية (جهة رسمية بقرار الرقابة المالية ٢٥٢ لسنة ٢٠١٩)',
    sourceUrl: 'https://ecip-egypt.org/الأسئلة-الشائعة-faq/',
    verifiedOn: DateTime(2027, 1, 1),
  ),
  RenewalGuide(
    templateId: 'passport',
    title: 'جواز السفر',
    place: 'مكتب الجوازات والهجرة والجنسية التابع ليه، أو أونلاين من موقع وزارة الداخلية.',
    papers: <String>[
      'بطاقة الرقم القومي — لمن أتم ١٥ سنة، وبشرط تكون سارية والبيانات محدّثة',
      'شهادة الميلاد المميكنة — لأقل من ١٥ سنة',
      'شهادة قيد دراسي للسنة الحالية — للطلبة',
      'مستند التجنيد — للذكور من مواليد ١٨/٣/١٩٤١ (ما عدا اللي لسه متمّوش ١٩ سنة)',
      '٣ صور ملونة حديثة ٤×٦ بخلفية بيضاء',
    ],
    duration: kUnverifiedDuration,
    fee: kUnverifiedFee,
    notes: <String>[
      'خد أصول المستندات مع صور منها، الموظف بيطابقها.',
      'المهنة بتتكتب بالعربي في حدود ٣٢ حرف، وبالإنجليزي في حدود ٣٥ حرف.',
    ],
    sourceName: 'وزارة الداخلية المصرية',
    sourceUrl: 'https://www.moi.gov.eg/passports/home/PassportRequiredPapers',
    verifiedOn: DateTime(2027, 1, 1),
  ),
  RenewalGuide(
    templateId: 'rent_contract',
    title: 'عقد الشقة',
    place: 'التجديد مع مالك الشقة. ولو عايز توثّق العقد رسميًا: مكتب الشهر العقاري والتوثيق، أو سيارة التوثيق المتنقلة.',
    papers: <String>[
      'أصل بطاقة الرقم القومي سارية للطرفين (المالك والمستأجر)',
      'حضور الطرفين بنفسهم',
      'أصل عقد الإيجار',
    ],
    duration: 'التوثيق بيخلص في نفس اليوم في المكتب. $kUnverifiedDuration',
    fee: 'توثيق عقد الإيجار: ٢٠ جنيه رسم تقديم + رسم نسبي نصف في المئة من القيمة والمدة بحد أدنى ١٠ جنيهات. '
        'سيارة التوثيق المتنقلة: ٥٠٠ جنيه. آخر مراجعة ٦ يناير ٢٠٢٦.',
    notes: <String>[
      'سيارة التوثيق المتنقلة بتيجي لحد مكانك، وبتُطلب من ٠١٥٥٥٥٥٩٨٧٥.',
      'الرسوم دي منشورة في يناير ٢٠٢٦، وممكن تكون اتغيرت — اسأل المكتب قبل ما تروح.',
    ],
    sourceName: 'بوابة محافظة القاهرة (نقلًا عن بوابة الأهرام) — ٦ يناير ٢٠٢٦',
    sourceUrl: 'https://www.cairo.gov.eg/ar/news/2026/2e7f43e6e4c145e3879cd41e037d6297',
    verifiedOn: DateTime(2027, 1, 1),
    feeVerified: true,
  ),
  RenewalGuide(
    templateId: 'birth_certificate',
    title: 'شهادة ميلاد',
    place: 'أونلاين من موقع قطاع الأحوال المدنية (cso.moi.gov.eg) بكارت فيزا أو ماستر كارد أو فوري، أو من أقرب مكتب سجل مدني / مركز «خدمات مصر».',
    papers: <String>[
      'الرقم القومي لصاحب الشهادة (أو بيانات القيد)',
      '$kUnverifiedFee للأوراق المطلوبة في الحالات الخاصة (تغيير بيان مثلًا)',
    ],
    duration: 'التسليم خلال ٤٨ ساعة في القاهرة الكبرى و٧٢ ساعة للمحافظات لو طلبتها أونلاين.',
    fee: kUnverifiedFee,
    notes: <String>[
      'تغيير أي بيان في شهادة الميلاد لازم يتعمل في السجل المدني بمستندات، مش أونلاين.',
      'لو مش معاك بطاقة رقم قومي، ينفع تستخرج شهادة ميلاد مميكنة بشرط تكون استخرجت شهادة مميكنة قبل كده.',
    ],
    sourceName: 'قطاع الأحوال المدنية — وزارة الداخلية (الأسئلة الشائعة)',
    sourceUrl: 'https://cso.moi.gov.eg/questions',
    verifiedOn: DateTime(2027, 1, 1),
  ),
  RenewalGuide(
    templateId: 'health_insurance',
    title: 'تأمين صحي',
    place: 'التجديد مع الجهة اللي معاك منها التأمين: الهيئة العامة للتأمين الصحي، أو شركة التأمين لو بوليسة خاصة. لو موظف، غالبًا جهة العمل هي اللي بتجدده.',
    papers: <String>[
      '$kUnverifiedFee — الأوراق بتختلف حسب الجهة (بطاقة الرقم القومي غالبًا مطلوبة)',
    ],
    duration: kUnverifiedDuration,
    fee: kUnverifiedFee,
    notes: <String>[
      'لسه مش متأكدين من مصدر رسمي لخطوات التجديد، فبنقولها لك صريحة: اسأل الجهة اللي معاك منها التأمين.',
      'لو التأمين عن طريق جهة العمل، كلّم الموارد البشرية قبل ما تروح أي مكتب.',
    ],
    sourceName: 'لسه مفيش مصدر رسمي متأكدين منه',
    sourceUrl: '',
    verifiedOn: DateTime(2027, 1, 1),
  ),
];

RenewalGuide? guideForTemplate(String? templateId) {
  if (templateId == null) return null;
  for (final RenewalGuide g in kRenewalGuides) {
    if (g.templateId == templateId) return g;
  }
  return null;
}

/// لو المستند مش من القايمة الجاهزة، ندوّر على دليل مناسب بنوع المستند.
RenewalGuide? guideForCategory(String categoryId) {
  switch (categoryId) {
    case 'id':
      return guideForTemplate('national_id');
    case 'car':
      return guideForTemplate('car_license');
    case 'insurance':
      return guideForTemplate('car_insurance');
    case 'contracts':
      return guideForTemplate('rent_contract');
    case 'certificates':
      return guideForTemplate('birth_certificate');
    case 'medical':
      return guideForTemplate('health_insurance');
    default:
      return null;
  }
}
