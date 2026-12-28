import '../../../../shared/presentation/widgets/setup_wizard.dart';

// Each question gets its own page; visibility stays with its related field.
List<SetupStep> profileQuestionPages(List<SetupStep> sections) {
  const titles = [
    [
      'اسمت چیه؟',
      'نام خانوادگی‌ات چیه؟',
      'دوست داری با چه اسمی دیده شوی؟',
      'تاریخ تولدت کیه؟',
    ],
    ['جنسیت خودت', 'وضعیت رابطه‌ات', 'از این آشنایی چه می‌خواهی؟'],
    [
      'شغلت چیه؟',
      'کجا کار می‌کنی؟',
      'تحصیلاتت',
      'دانشگاهت',
      'قدت چقدره؟',
      'وزنت چقدره؟',
    ],
    ['کدام شهر زندگی می‌کنی؟'],
    ['ویژگی‌های خودت', 'شخصیت تو', 'رنگ چشم‌هایت', 'رنگ پوستت'],
    ['چه چیزهایی دوست داری؟', 'کمی از خودت بگو'],
    ['چه زبان‌هایی بلدی؟', 'چه ویژگی‌هایی برایت ارزشمندند؟'],
    ['عکس‌های تو'],
    ['پروفایلت آماده است'],
  ];
  final result = <SetupStep>[];
  for (var section = 0; section < sections.length; section++) {
    final source = sections[section];
    final groups = section == 0
        ? [
            [0],
            [1],
            [2],
            [3, 4],
          ]
        : section == 2
        ? [
            [0, 1],
            [2, 3],
            [4, 5],
            [6, 7],
            [8],
            [9],
          ]
        : List.generate(source.children.length, (index) => [index]);
    for (var index = 0; index < groups.length; index++)
      result.add(
        SetupStep(
          title: titles[section][index],
          description: source.description,
          icon: source.icon,
          children: groups[index]
              .map((child) => source.children[child])
              .toList(),
        ),
      );
  }
  return result;
}
