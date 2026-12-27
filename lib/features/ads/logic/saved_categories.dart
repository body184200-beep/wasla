import '../../../core/store.dart';
import 'content.dart';

const _key = 'ad_categories';

extension SavedCategories on Library {
  List<String> get savedCategories =>
      List<String>.from(this[_key]?['names'] ?? const []);
}

class CategoryBook {
  final StoreCubit store;
  final Draft draft;
  CategoryBook(this.store, this.draft);

  Set<String> get _selection => draft.state['types'] ?? const <String>{};
  List<String> get saved => store.state.savedCategories;

  Future<String?> _commit(
    List<String> names,
    Set<String> selected, {
    String? input,
  }) async {
    final error = await store.save(_key, {'names': names});
    if (error == null && !draft.isClosed) {
      draft.patch({
        'types': selected,
        if (input != null && draft.state['custom'] == input) ...{
          'custom': '',
          'inputRevision': (draft.state['inputRevision'] ?? 0) + 1,
        },
      });
    }
    return error;
  }

  Future<String?> add() async {
    final raw = draft.state['custom'] as String? ?? '';
    final incoming = AdCategories(custom: raw).names;
    if (incoming.isEmpty) return 'اكتب اسم صنف الأول.';
    final names = saved;
    final known = {
      for (final item in [...types, ...names]) item.toLowerCase(): item,
    };
    final selected = {..._selection};
    for (final item in incoming) {
      final existing = known[item.toLowerCase()];
      if (existing == null) names.add(item);
      selected.add(existing ?? item);
    }
    return _commit(names, selected, input: raw);
  }

  String? validate(String original, String text) {
    final parsed = AdCategories(custom: western(text)).names;
    if (parsed.length != 1) return 'اكتب اسم صنف واحد.';
    final name = parsed.single.toLowerCase();
    if ([
      ...types,
      ...saved,
    ].any((item) => item != original && item.toLowerCase() == name)) {
      return 'الصنف ده موجود بالفعل.';
    }
    return null;
  }

  Future<String?> change(String original, {String? renameTo}) async {
    final names = saved;
    final index = names.indexOf(original);
    if (index < 0) return 'الصنف ده مش موجود.';
    String? next;
    if (renameTo == null) {
      names.removeAt(index);
    } else {
      final error = validate(original, renameTo);
      if (error != null) return error;
      next = AdCategories(custom: western(renameTo)).names.single;
      names[index] = next;
    }
    return _commit(names, {
      for (final item in _selection)
        if (item != original) item else if (next != null) next,
    });
  }
}
