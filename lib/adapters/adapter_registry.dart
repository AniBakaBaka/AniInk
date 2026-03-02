import 'base_adapter.dart';
import 'baozi/baozi_adapter.dart';
import 'eight_comic/eight_comic_adapter.dart';
import 'godamh/godamh_adapter.dart';
import 'mangadex/mangadex_adapter.dart';
import 'manhuagui/manhuagui_adapter.dart';

class AdapterRegistry {
  static final AdapterRegistry _instance = AdapterRegistry._internal();
  factory AdapterRegistry() => _instance;
  AdapterRegistry._internal();

  final Map<String, MangaAdapter> _adapters = {};

  void init() {
    _register(BaoziAdapter());
    _register(EightComicAdapter());
    _register(GodamhAdapter());
    _register(MangaDexAdapter());
    _register(ManhuaguiAdapter());
  }

  void _register(MangaAdapter adapter) {
    _adapters[adapter.identifier] = adapter;
  }

  MangaAdapter? getAdapter(String identifier) => _adapters[identifier];

  MangaAdapter requireAdapter(String identifier) {
    final adapter = _adapters[identifier];
    if (adapter == null) {
      throw StateError('No adapter registered for "$identifier"');
    }
    return adapter;
  }

  List<MangaAdapter> get allAdapters => _adapters.values.toList();

  List<String> get allIdentifiers => _adapters.keys.toList();

  MangaAdapter get defaultAdapter => _adapters.values.first;
}
