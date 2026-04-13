import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/app_constants.dart';
import '../../../domain/models/chore_item.dart';
import '../../providers/providers.dart';
import '../../widgets/error_fallback.dart';

class ChoreItemManagementScreen extends ConsumerWidget {
  const ChoreItemManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemsAsync = ref.watch(choreItemsNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('家事項目管理')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddDialog(context, ref),
        child: const Icon(Icons.add),
      ),
      body: itemsAsync.when(
        data: (items) {
          if (items.isEmpty) {
            return const Center(child: Text('家事項目がありません'));
          }
          return ReorderableListView.builder(
            itemCount: items.length,
            onReorder: (oldIndex, newIndex) => ref
                .read(choreItemsNotifierProvider.notifier)
                .reorder(oldIndex, newIndex),
            itemBuilder: (context, index) {
              final item = items[index];
              return ListTile(
                key: ValueKey(item.id),
                leading: CircleAvatar(child: Text('${item.points}')),
                title: Text(item.name),
                subtitle: Text('${item.points} pt'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      tooltip: '編集',
                      onPressed: () =>
                          _showEditDialog(context, ref, item),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      tooltip: '削除',
                      onPressed: () =>
                          _showDeleteConfirm(context, ref, item),
                    ),
                    const Icon(Icons.drag_handle),
                  ],
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => ErrorFallback(error: e, stackTrace: st),
      ),
    );
  }

  Future<void> _showAddDialog(BuildContext context, WidgetRef ref) async {
    final nameCtrl = TextEditingController();
    final pointsCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('家事項目追加'),
        content: _ChoreItemForm(
          formKey: formKey,
          nameController: nameCtrl,
          pointsController: pointsCtrl,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(ctx);
              await _execute(
                context,
                () => ref.read(choreItemsNotifierProvider.notifier).add(
                      nameCtrl.text.trim(),
                      int.parse(pointsCtrl.text),
                    ),
              );
            },
            child: const Text('追加'),
          ),
        ],
      ),
    );
  }

  Future<void> _showEditDialog(
      BuildContext context, WidgetRef ref, ChoreItem item) async {
    final nameCtrl = TextEditingController(text: item.name);
    final pointsCtrl = TextEditingController(text: '${item.points}');
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('家事項目編集'),
        content: _ChoreItemForm(
          formKey: formKey,
          nameController: nameCtrl,
          pointsController: pointsCtrl,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(ctx);
              await _execute(
                context,
                () => ref.read(choreItemsNotifierProvider.notifier).editItem(
                      item.copyWith(
                        name: nameCtrl.text.trim(),
                        points: int.parse(pointsCtrl.text),
                      ),
                    ),
              );
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }

  Future<void> _showDeleteConfirm(
      BuildContext context, WidgetRef ref, ChoreItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('削除確認'),
        content: Text('「${item.name}」を削除しますか？\n（過去の記録は残ります）'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child:
                const Text('削除', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (!context.mounted) return;
    await _execute(
      context,
      () => ref
          .read(choreItemsNotifierProvider.notifier)
          .delete(item.id!),
    );
  }

  Future<void> _execute(
      BuildContext context, Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (!context.mounted) return;
      final msg = e.toString().contains('UNIQUE')
          ? '同じ名前の項目が既に存在します'
          : '処理に失敗しました。再度お試しください';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(msg)));
    }
  }
}

// ── 共通フォーム（追加・編集で再利用） ───────────────────────────────────────

class _ChoreItemForm extends StatelessWidget {
  const _ChoreItemForm({
    required this.formKey,
    required this.nameController,
    required this.pointsController,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController pointsController;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: nameController,
            autofocus: true,
            maxLength: AppConstants.maxNameLength,
            decoration: const InputDecoration(labelText: '家事名'),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? '名前を入力してください' : null,
          ),
          TextFormField(
            controller: pointsController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: '配点',
              suffixText: 'pt',
            ),
            validator: (v) {
              final n = int.tryParse(v ?? '');
              if (n == null) return '数値を入力してください';
              if (n < AppConstants.minPoints || n > AppConstants.maxPoints) {
                return '${AppConstants.minPoints}〜${AppConstants.maxPoints} の範囲で入力してください';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }
}
