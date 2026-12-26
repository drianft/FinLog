import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:finlog/core/models/transaction_model.dart';
import 'package:finlog/core/models/wallet.dart';
import 'package:finlog/core/theme/app_theme.dart';
import 'package:finlog/core/widgets/finlog_logo.dart';
import 'package:finlog/features/auth/providers/auth_providers.dart';
import 'package:finlog/features/dashboard/widgets/safe_spend_card.dart';
import 'package:finlog/features/insights/widgets/qa_bubble_card.dart';
import 'package:finlog/features/parser/models/parse_models.dart';
import 'package:finlog/features/transactions/providers/finance_providers.dart';
import 'package:finlog/features/transactions/widgets/chat_input_bar.dart';
import 'package:finlog/features/transactions/widgets/edit_confirm_card.dart';
import 'package:finlog/features/transactions/widgets/transaction_confirm_card.dart';
import 'package:finlog/features/transactions/widgets/transaction_history_section.dart';
import 'package:finlog/features/transfer_data/widgets/reset_data_sheet.dart';
import 'package:finlog/features/wallets/widgets/wallet_carousel.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final financeAsync = ref.watch(financeControllerProvider);
    final filter = ref.watch(transactionFilterProvider);
    final filteredTxs = ref.watch(filteredTransactionsProvider);
    final chat = ref.watch(chatControllerProvider);
    final isCloud = ref.watch(supabaseInitializedProvider);
    final currentUser = ref.watch(currentUserProvider);
    final isAiConfigured = ref
        .watch(aiParserServiceProvider)
        .isRemoteConfigured;

    final statusIcon = isCloud && currentUser != null
        ? Icons.cloud_done_rounded
        : (isAiConfigured
              ? Icons.auto_awesome_rounded
              : Icons.offline_bolt_rounded);
    final statusLabel = isCloud && currentUser != null
        ? (isAiConfigured ? 'Cloud dan AI aktif' : 'Terhubung ke cloud')
        : (isAiConfigured ? 'AI hibrida' : 'Mode offline');

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            FinLogLogo(size: 34, borderRadius: 10, markScale: 1.15),
            SizedBox(width: 10),
            Flexible(child: Text('FinLog')),
          ],
        ),
        actions: [
          Tooltip(
            message: statusLabel,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Icon(statusIcon, size: 22, color: AppTheme.primarySeed),
            ),
          ),
          if (currentUser != null)
            IconButton(
              tooltip: 'Akun',
              icon: const Icon(Icons.account_circle_outlined),
              onPressed: () => _openAccountSheet(
                context,
                ref,
                email: currentUser.email ?? 'Akun FinLog',
                finance: financeAsync.value,
                isCloud: isCloud,
              ),
            ),
        ],
      ),
      body: financeAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline_rounded, size: 42),
                const SizedBox(height: 8),
                Text('Gagal memuat database: $err'),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () =>
                      ref.read(financeControllerProvider.notifier).refresh(),
                  child: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
        data: (finance) {
          return Column(
            children: [
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () =>
                      ref.read(financeControllerProvider.notifier).refresh(),
                  child: ListView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                    children: [
                      SafeSpendCard(
                        snapshot: finance.safeSpend,
                        settings: finance.budgetSettings,
                        onEditBudget: () =>
                            _openBudgetSheet(context, ref, finance),
                      ),
                      const SizedBox(height: 18),
                      WalletCarousel(
                        wallets: finance.wallets,
                        totalBalance: finance.totalBalance,
                        selectedWalletId: filter.walletId,
                        onSelectWallet: (walletId) => ref
                            .read(transactionFilterProvider.notifier)
                            .toggleWallet(walletId),
                        onAddWallet: () => _openWalletSheet(context, ref),
                        onEditWallet: (wallet) =>
                            _openWalletSheet(context, ref, existing: wallet),
                      ),
                      const SizedBox(height: 18),
                      TransactionHistorySection(
                        finance: finance,
                        transactions: filteredTxs,
                        filter: filter,
                        onSearchChanged: (q) => ref
                            .read(transactionFilterProvider.notifier)
                            .setSearchQuery(q),
                        onSelectDatePreset: (preset) => ref
                            .read(transactionFilterProvider.notifier)
                            .setDatePreset(preset),
                        onSelectSpecificDate: (date) => ref
                            .read(transactionFilterProvider.notifier)
                            .setSpecificDate(date),
                        onToggleCategory: (catId) => ref
                            .read(transactionFilterProvider.notifier)
                            .toggleCategory(catId),
                        onToggleType: (type) => ref
                            .read(transactionFilterProvider.notifier)
                            .toggleType(type),
                        onClearFilters: () => ref
                            .read(transactionFilterProvider.notifier)
                            .clearAll(),
                        onDeleteTransaction: (tx) =>
                            _handleDeleteTransaction(context, ref, tx),
                        onEditTransaction: (updated) =>
                            _handleEditTransaction(context, ref, updated),
                      ),
                    ],
                  ),
                ),
              ),
              if (chat.warningMessage != null)
                Container(
                  margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.warningAmber.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppTheme.warningAmber.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: AppTheme.warningAmber,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          chat.warningMessage!,
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                      InkWell(
                        onTap: () => ref
                            .read(chatControllerProvider.notifier)
                            .dismissWarning(),
                        child: const Icon(Icons.close_rounded, size: 17),
                      ),
                    ],
                  ),
                ),
              if (chat.qaMessages.isNotEmpty)
                QaBubbleCard(
                  answer: chat.qaMessages.first,
                  onDismiss: () =>
                      ref.read(chatControllerProvider.notifier).dismissQaAt(0),
                ),
              if (chat.hasPendingEdit)
                EditConfirmCard(
                  command: chat.pendingEditCommand!,
                  source: chat.pendingEditSource ?? ParseSource.localRegex,
                  finance: finance,
                  isApplying: chat.isApplyingEdit,
                  onUpdateCommand: (updated) => ref
                      .read(chatControllerProvider.notifier)
                      .updatePendingEdit(updated),
                  onCancel: () => ref
                      .read(chatControllerProvider.notifier)
                      .clearPendingEdit(),
                  onConfirmApply: () => _handleConfirmEdit(context, ref, chat),
                ),
              if (chat.hasPendingDrafts)
                TransactionConfirmCard(
                  drafts: chat.pendingDrafts,
                  source: chat.pendingSource ?? ParseSource.localRegex,
                  wallets: finance.wallets,
                  categories: finance.categories,
                  onUpdateDraft: (idx, updated) => ref
                      .read(chatControllerProvider.notifier)
                      .updateDraft(idx, updated),
                  onRemoveDraft: (idx) => ref
                      .read(chatControllerProvider.notifier)
                      .removeDraft(idx),
                  onCancel: () =>
                      ref.read(chatControllerProvider.notifier).clearDrafts(),
                  onConfirmSave: () => _handleConfirmSave(context, ref, chat),
                ),
              ChatInputBar(
                isParsing: chat.isParsing,
                onSubmit: (text) =>
                    ref.read(chatControllerProvider.notifier).submitInput(text),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openBudgetSheet(
    BuildContext context,
    WidgetRef ref,
    FinanceState finance,
  ) async {
    final updated = await showBudgetSettingsSheet(
      context,
      initial: finance.budgetSettings,
      evaluation: finance.budgetEvaluation,
    );
    if (updated != null) {
      await ref
          .read(financeControllerProvider.notifier)
          .saveBudgetSettings(updated);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              behavior: SnackBarBehavior.floating,
              margin: EdgeInsets.fromLTRB(12, 0, 12, 112),
              duration: Duration(seconds: 2),
              persist: false,
              dismissDirection: DismissDirection.horizontal,
              content: Text('Pengaturan budget berhasil disimpan'),
            ),
          );
      }
    }
  }

  Future<void> _openWalletSheet(
    BuildContext context,
    WidgetRef ref, {
    Wallet? existing,
  }) async {
    final result = await showWalletFormSheet(context, existing: existing);
    if (result == null) return;

    final controller = ref.read(financeControllerProvider.notifier);
    if (result.deleteRequested && existing?.id != null) {
      final deleted = await controller.deleteWallet(existing!.id!);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 112),
              duration: const Duration(seconds: 2),
              persist: false,
              dismissDirection: DismissDirection.horizontal,
              content: Text(
                deleted ? 'Dompet ${existing.name} dihapus' : 'Dompet tidak bisa dihapus karena masih dipakai transaksi',
              ),
            ),
          );
      }
      return;
    }

    final wallet = result.wallet;
    if (wallet == null) return;

    if (existing == null) {
      await controller.addWallet(
        name: wallet.name,
        type: wallet.type,
        balance: wallet.balance,
        iconName: wallet.iconName,
        colorHex: wallet.colorHex,
      );
    } else {
      await controller.updateWallet(wallet);
    }
  }

  Future<void> _handleConfirmSave(
    BuildContext context,
    WidgetRef ref,
    ChatState chat,
  ) async {
    final drafts = chat.pendingDrafts;
    final rawInput = chat.pendingRawInput;
    if (drafts.isEmpty) return;

    final result = await ref
        .read(financeControllerProvider.notifier)
        .saveParsedTransactions(drafts, rawInput: rawInput);
    ref.read(chatControllerProvider.notifier).clearDrafts();
    HapticFeedback.mediumImpact();

    if (!context.mounted) return;
    final learnedNote = result.learnedRules.isNotEmpty
        ? ' • Auto-learn: ${result.learnedRules.join(', ')}'
        : '';

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 112),
          duration: const Duration(seconds: 2),
          persist: false,
          dismissDirection: DismissDirection.horizontal,
          content: Text(
            '${result.savedIds.length} transaksi tersimpan$learnedNote',
          ),
          action: SnackBarAction(
            label: 'Urungkan',
            onPressed: () {
              ref
                  .read(financeControllerProvider.notifier)
                  .undoTransactions(result.savedIds);
            },
          ),
        ),
      );
  }

  Future<void> _handleDeleteTransaction(
    BuildContext context,
    WidgetRef ref,
    TransactionModel tx,
  ) async {
    if (tx.id == null) return;
    final deleted = await ref
        .read(financeControllerProvider.notifier)
        .deleteTransaction(tx.id!);
    if (deleted == null || !context.mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 112),
          duration: const Duration(seconds: 2),
          persist: false,
          dismissDirection: DismissDirection.horizontal,
          content: Text('Transaksi "${deleted.note}" dihapus'),
          action: SnackBarAction(
            label: 'Urungkan',
            onPressed: () {
              ref
                  .read(financeControllerProvider.notifier)
                  .restoreTransaction(deleted);
            },
          ),
        ),
      );
  }

  Future<void> _handleConfirmEdit(
    BuildContext context,
    WidgetRef ref,
    ChatState chat,
  ) async {
    final command = chat.pendingEditCommand;
    if (command == null || chat.isApplyingEdit) return;

    ref.read(chatControllerProvider.notifier).setApplyingEdit(true);
    HapticFeedback.mediumImpact();

    try {
      final result = await ref
          .read(financeControllerProvider.notifier)
          .executeBulkEdit(command);
      ref.read(chatControllerProvider.notifier).clearPendingEdit();

      if (!context.mounted) return;
      if (result.affectedCount == 0) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              behavior: SnackBarBehavior.floating,
              margin: EdgeInsets.fromLTRB(12, 0, 12, 112),
              duration: Duration(seconds: 2),
              persist: false,
              dismissDirection: DismissDirection.horizontal,
              content: Text('Tidak ada transaksi yang perlu diubah.'),
            ),
          );
        return;
      }

      final verb = result.action == EditActionType.delete
          ? 'dihapus'
          : 'diubah';
      final learnedSuffix = result.learnedRule != null
          ? ' • Diingat: ${result.learnedRule}'
          : '';

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 112),
            duration: const Duration(seconds: 4),
            persist: false,
            dismissDirection: DismissDirection.horizontal,
            content: Text(
              '${result.affectedCount} transaksi berhasil $verb$learnedSuffix',
            ),
            action: SnackBarAction(
              label: 'Urungkan',
              onPressed: () {
                ref
                    .read(financeControllerProvider.notifier)
                    .undoBulkEdit(result);
              },
            ),
          ),
        );
    } catch (_) {
      ref.read(chatControllerProvider.notifier).setApplyingEdit(false);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: EdgeInsets.fromLTRB(12, 0, 12, 112),
            duration: Duration(seconds: 3),
            persist: false,
            dismissDirection: DismissDirection.horizontal,
            content: Text('Gagal menerapkan perubahan. Coba lagi.'),
          ),
        );
    }
  }

  Future<void> _handleEditTransaction(
    BuildContext context,
    WidgetRef ref,
    TransactionModel updated,
  ) async {
    HapticFeedback.mediumImpact();
    await ref
        .read(financeControllerProvider.notifier)
        .updateTransaction(updated);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.fromLTRB(12, 0, 12, 112),
          duration: Duration(seconds: 2),
          persist: false,
          dismissDirection: DismissDirection.horizontal,
          content: Text('Transaksi berhasil diperbarui'),
        ),
      );
  }

  Future<void> _openAccountSheet(
    BuildContext context,
    WidgetRef ref, {
    required String email,
    required FinanceState? finance,
    required bool isCloud,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Akun Cloud Supabase',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.cloud_done_rounded,
                      color: AppTheme.primarySeed,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        email,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (finance != null) ...[
                const SizedBox(height: 12),
                Material(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: AppTheme.line),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    key: const Key('account_reset_data_tile'),
                    leading: const Icon(
                      Icons.delete_sweep_outlined,
                      color: AppTheme.expenseRed,
                    ),
                    title: const Text(
                      'Reset Data Aplikasi',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: AppTheme.ink,
                      ),
                    ),
                    subtitle: const Text(
                      'Hapus semua transaksi atau reset ke awal',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.muted,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: AppTheme.muted,
                    ),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      handleResetData(
                        context,
                        ref,
                        finance: finance,
                        isCloud: isCloud,
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    Navigator.of(sheetContext).pop();
                    ref.read(chatControllerProvider.notifier).clearDrafts();
                    ref
                        .read(chatControllerProvider.notifier)
                        .clearPendingEdit();
                    ref.read(transactionFilterProvider.notifier).clearAll();
                    await ref.read(authControllerProvider).signOut();
                  },
                  icon: const Icon(
                    Icons.logout_rounded,
                    color: AppTheme.expenseRed,
                  ),
                  label: const Text(
                    'Keluar Akun',
                    style: TextStyle(color: AppTheme.expenseRed),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppTheme.expenseRed),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
