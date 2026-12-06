import 'package:shared_preferences/shared_preferences.dart';

/// Abstraction du stockage persistant, pour pouvoir tester le magasin
/// sans dépendre du plugin `shared_preferences`.
abstract class Stockage {
  Future<String?> lire();
  Future<void> ecrire(String contenu);
}

/// Stockage réel : `shared_preferences` (clé/valeur natif Android/iOS/web).
class StockagePrefs implements Stockage {
  static const String _cle = 'parcmetre-state';

  @override
  Future<String?> lire() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_cle);
  }

  @override
  Future<void> ecrire(String contenu) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cle, contenu);
  }
}

/// Stockage en mémoire, utilisé par les tests unitaires.
class StockageMemoire implements Stockage {
  StockageMemoire([this._contenu]);

  String? _contenu;

  String? get contenu => _contenu;

  @override
  Future<String?> lire() async => _contenu;

  @override
  Future<void> ecrire(String contenu) async {
    _contenu = contenu;
  }
}
