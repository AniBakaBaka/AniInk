import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../adapters/adapter_registry.dart';
import '../adapters/base_adapter.dart';
import '../models/manga_source.dart';

final adapterRegistryProvider = Provider<AdapterRegistry>((ref) {
  final registry = AdapterRegistry();
  registry.init();
  return registry;
});

final allSourcesProvider = Provider<List<MangaSource>>((ref) {
  final registry = ref.watch(adapterRegistryProvider);
  return registry.allAdapters.map((a) => a.source).toList();
});

final currentSourceIdProvider = StateProvider<String>((ref) {
  final registry = ref.watch(adapterRegistryProvider);
  return registry.defaultAdapter.identifier;
});

final currentAdapterProvider = Provider<MangaAdapter>((ref) {
  final registry = ref.watch(adapterRegistryProvider);
  final sourceId = ref.watch(currentSourceIdProvider);
  return registry.requireAdapter(sourceId);
});
