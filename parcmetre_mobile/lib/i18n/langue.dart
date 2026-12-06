/// Langues disponibles dans l'application.
enum Langue { fr, en }

extension LangueLibelle on Langue {
  /// Code affiché dans le sélecteur de langue (« FR » / « EN »).
  String get code => this == Langue.en ? 'EN' : 'FR';

  /// Nom complet de la langue (infobulle du sélecteur).
  String get nom => this == Langue.en ? 'English' : 'Français';
}

/// Convertit la valeur persistée (« fr » / « en ») en [Langue].
Langue langueDepuisNom(String? nom) =>
    nom == Langue.en.name ? Langue.en : Langue.fr;

/// Convertit la langue de l'appareil (« en-GB », « fr-FR »…) en [Langue].
/// Les langues non prises en charge retombent sur le français.
Langue langueDepuisCode(String? code) {
  final propre = (code ?? '').toLowerCase();
  if (propre.startsWith('en')) return Langue.en;
  return Langue.fr;
}
