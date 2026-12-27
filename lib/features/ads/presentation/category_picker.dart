import '../../../core/ui.dart';
import '../logic/content.dart';
import '../logic/saved_categories.dart';

class CategoryPicker extends StatelessWidget {
  final AdCategories categories;
  const CategoryPicker(this.categories, {super.key});

  Future<void> _save(BuildContext context, CategoryBook book) async {
    final error = await book.add();
    if (context.mounted && error != null) tell(context, error);
  }

  @override
  Widget build(BuildContext context) {
    final draft = context.watch<Draft>();
    final book = CategoryBook(context.watch<StoreCubit>(), draft);
    final saved = book.saved;
    final pending = categories.custom.isNotEmpty;
    return PopScope(
      onPopInvokedWithResult: (popped, _) async {
        if (popped && pending) await _save(context, book);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              heading('اختار صنف أو أكتر'),
              if (saved.isNotEmpty)
                TextButton.icon(
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('إدارة أصنافي'),
                  onPressed: () async {
                    if (pending) {
                      final error = await book.add();
                      if (!context.mounted) return;
                      if (error != null) {
                        tell(context, error);
                        return;
                      }
                    }
                    if (context.mounted) {
                      await showModalBottomSheet<void>(
                        context: context,
                        useSafeArea: true,
                        isScrollControlled: true,
                        builder: (_) => FractionallySizedBox(
                          heightFactor: .7,
                          child: _ManageCategories(book),
                        ),
                      );
                    }
                  },
                ),
            ],
          ),
          Wrap(
            spacing: 6,
            children: [
              for (final type in [...types, ...saved])
                FilterChip(
                  label: Text(type),
                  selected: categories.selected.contains(type),
                  onSelected: (_) =>
                      draft.set('types', categories.toggle(type)),
                ),
            ],
          ),
          Field(
            'custom',
            'أو اكتب أصناف من عندك',
            key: ValueKey(draft.state['inputRevision'] ?? 0),
            onSubmitted: (_) => _save(context, book),
          ),
          const Text(
            'افصل بفاصلة، زي حلويات، مخبوزات. الأصناف بتتحفظ كمان لما ترجع من الشاشة.',
          ),
          if (pending)
            action('احفظ الأصناف', () => _save(context, book), Icons.add),
        ],
      ),
    );
  }
}

class _ManageCategories extends StatelessWidget {
  final CategoryBook book;
  const _ManageCategories(this.book);
  Future<void> _edit(
    BuildContext context,
    String name, {
    bool delete = false,
  }) async {
    final form = GlobalKey<FormState>();
    var value = name;
    final accept = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        title: Text(delete ? 'تمسح «$name» من أصنافك؟' : 'تعديل الصنف'),
        content: delete
            ? const Text('المنتجات والفواتير هتفضل زي ما هي.')
            : Form(
                key: form,
                child: TextFormField(
                  initialValue: name,
                  autofocus: true,
                  decoration: const InputDecoration(labelText: 'اسم الصنف'),
                  onChanged: (v) => value = v,
                  validator: (v) => book.validate(name, v ?? ''),
                ),
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('إلغاء'),
          ),
          action(delete ? 'امسح' : 'حفظ', () {
            if (delete || form.currentState!.validate())
              Navigator.pop(dialog, true);
          }),
        ],
      ),
    );
    if (accept != true || !context.mounted) return;
    final error = await book.change(name, renameTo: delete ? null : value);
    if (!context.mounted) return;
    if (error != null) {
      tell(context, error);
      return;
    }
    if (book.saved.isEmpty) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final saved = context.watch<StoreCubit>().state.savedCategories;
    return SafeArea(
      child: Column(
        children: [
          ListTile(title: heading('إدارة أصنافي'), trailing: CloseButton()),
          Expanded(
            child: ListView.builder(
              itemCount: saved.length,
              itemBuilder: (context, index) {
                final name = saved[index];
                return ListTile(
                  title: Text(name),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'تعديل $name',
                        onPressed: () => _edit(context, name),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        tooltip: 'مسح $name',
                        onPressed: () => _edit(context, name, delete: true),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
