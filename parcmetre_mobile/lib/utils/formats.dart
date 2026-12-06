import '../i18n/langue.dart';

const List<String> _moisCourtsEn = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String _deux(int valeur) => valeur.toString().padLeft(2, '0');

/// 1200 millimes -> « 1,200 DT »
String formatDT(int millimes) {
  final dinars = (millimes / 1000).toStringAsFixed(3).replaceAll('.', ',');
  return '$dinars DT';
}

/// « 22/01/2022 » en français, « Jan 22, 2022 » en anglais.
String formatDate(DateTime d, [Langue langue = Langue.fr]) {
  if (langue == Langue.en) {
    return '${_moisCourtsEn[d.month - 1]} ${d.day}, ${d.year}';
  }
  return '${_deux(d.day)}/${_deux(d.month)}/${d.year}';
}

/// « 15:19 »
String formatHeure(DateTime d) => '${_deux(d.hour)}:${_deux(d.minute)}';

/// « 22/01/2022 à 15:19 » — « at » en anglais.
String formatDateHeure(DateTime d, [Langue langue = Langue.fr]) =>
    '${formatDate(d, langue)} ${langue == Langue.en ? 'at' : 'à'} ${formatHeure(d)}';

/// « 22/01/2022 12:00 » (format du ticket, numérique dans les deux langues)
String formatDateHeureTicket(DateTime d) =>
    '${_deux(d.day)}/${_deux(d.month)}/${d.year} ${formatHeure(d)}';

/// Une durée exprimée en minutes.
String formatMinutes(int minutes) => '$minutes min';
