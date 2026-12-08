import 'package:material_ui/material_ui.dart';

class Copy {
  Copy(BuildContext context)
    : nb = Localizations.localeOf(context).languageCode == 'nb';

  final bool nb;
  String t(String en, String no) => nb ? no : en;

  String get module => t('Water and energy', 'Vann og energi');
  String get profile => t('Profile', 'Profil');
  String get completed => t('Completed', 'Fullført');
  String get close => t('Close', 'Lukk');
  String activityCount(int done) => t(
    '$done of ${Activity.values.length} activities completed',
    '$done av ${Activity.values.length} aktiviteter fullført',
  );

  List<String> get names => [
    t('Distribution channels', 'Fordelingskanaler'),
    t('Water intake', 'Vanninntak'),
    t('Turbines', 'Turbiner'),
    t('Outlet', 'Utløp'),
  ];

  List<String> get descriptions => [
    t('Carry the water onward', 'Fordeler vannet videre'),
    t('Where the water starts', 'Startpunktet for vannet'),
    t('Drive the wheel', 'Driver hjulet'),
    t('Water returns', 'Vannet returneres'),
  ];
}

enum Activity {
  video(Icons.play_circle_outline),
  explore(Icons.map_outlined),
  quiz(Icons.quiz_outlined),
  practice(Icons.forum_outlined);

  const Activity(this.icon);
  final IconData icon;

  String title(Copy copy) => switch (this) {
    video => 'Video 1',
    explore => copy.t('How does it work?', 'Hvordan fungerer det?'),
    quiz => 'Quiz 1',
    practice => copy.t('Practice with assistant', 'Øv med assistenten'),
  };

  String description(Copy copy) => switch (this) {
    video => copy.t(
      'Watch the installation in action',
      'Se installasjonen i bruk',
    ),
    explore => copy.t(
      'Follow the water through four zones',
      'Følg vannet gjennom fire soner',
    ),
    quiz => copy.t('Check your understanding', 'Sjekk hva du har forstått'),
    practice => copy.t(
      'Explain it to a young visitor',
      'Forklar det for en ung besøkende',
    ),
  };
}
