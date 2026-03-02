import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/manga.dart';
import '../core/storage/local_storage.dart';

final favoritesProvider =
    StateNotifierProvider<FavoritesNotifier, List<Manga>>((ref) {
  return FavoritesNotifier();
});

class FavoritesNotifier extends StateNotifier<List<Manga>> {
  FavoritesNotifier() : super([]) {
    _load();
  }

  void _load() {
    state = LocalStorage.getFavorites();
  }

  Future<void> toggle(Manga manga) async {
    await LocalStorage.toggleFavorite(manga);
    _load();
  }

  Future<void> remove(String sourceId, String mangaId) async {
    await LocalStorage.removeFavorite(sourceId, mangaId);
    _load();
  }
}
