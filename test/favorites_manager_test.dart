import 'package:flutter_test/flutter_test.dart';
import 'package:exo_quest/data/services/favorites_manager.dart';

void main() {
  test('FavoritesManager singleton and default values', () {
    final manager1 = FavoritesManager();
    final manager2 = FavoritesManager();
    expect(identical(manager1, manager2), isTrue);

    manager1.reset();
    expect(manager1.isLoaded, isFalse);
    expect(manager1.favoriteCount, 0);
    expect(manager1.favorites, isEmpty);
    expect(manager1.isFavorite('nonexistent'), isFalse);
  });
}
