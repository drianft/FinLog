import 'package:finlog/core/models/category.dart';
import 'package:finlog/core/models/merchant_rule.dart';
import 'package:finlog/core/models/transaction_model.dart';
import 'package:finlog/core/models/wallet.dart';
import 'package:finlog/features/parser/models/parse_models.dart';

class LocalRegexParser {
  const LocalRegexParser();

  static const Map<String, String> _knownMerchants = {
    'indomaret': 'Jajan',
    'alfamart': 'Jajan',
    'alfamidi': 'Belanja',
    'lawson': 'Jajan',
    'familymart': 'Jajan',
    'starbucks': 'Jajan',
    'kopi kenangan': 'Jajan',
    'janji jiwa': 'Jajan',
    'fore': 'Jajan',
    'point coffee': 'Jajan',
    'mixue': 'Jajan',
    'chatime': 'Jajan',
    'boba': 'Jajan',
    'mcd': 'Makan & Minum',
    'mcdonalds': 'Makan & Minum',
    'kfc': 'Makan & Minum',
    'hokben': 'Makan & Minum',
    'warteg': 'Makan & Minum',
    'padang': 'Makan & Minum',
    'gofood': 'Makan & Minum',
    'grabfood': 'Makan & Minum',
    'shopeefood': 'Makan & Minum',
    'gojek': 'Transportasi',
    'grab': 'Transportasi',
    'maxim': 'Transportasi',
    'bluebird': 'Transportasi',
    'pertamina': 'Transportasi',
    'shell': 'Transportasi',
    'mrt': 'Transportasi',
    'krl': 'Transportasi',
    'transjakarta': 'Transportasi',
    'pln': 'Tagihan',
    'pdam': 'Tagihan',
    'indihome': 'Tagihan',
    'biznet': 'Tagihan',
    'telkomsel': 'Tagihan',
    'xl': 'Tagihan',
    'indosat': 'Tagihan',
    'netflix': 'Tagihan',
    'spotify': 'Tagihan',
    'tokopedia': 'Belanja',
    'shopee': 'Belanja',
    'lazada': 'Belanja',
    'blibli': 'Belanja',
    'uniqlo': 'Belanja',
    'superindo': 'Belanja',
    'hypermart': 'Belanja',
    'transmart': 'Belanja',
  };

  static const Map<String, List<String>> _expenseCategoryKeywords = {
    'Makan & Minum': [
      'makan',
      'makn',
      'sarapan',
      'lunch',
      'dinner',
      'bakso',
      'mie',
      'nasi',
      'ayam',
      'soto',
      'sate',
      'minum',
      'warkop',
      'resto',
      'cafe',
      'kafe',
      'kantin',
      'lauk',
      'galon',
    ],
    'Jajan': [
      'jajan',
      'jajn',
      'ngopi',
      'kopi',
      'coffee',
      'es ',
      'snack',
      'cemilan',
      'camilan',
      'roti',
      'kue',
      'martabak',
      'gorengan',
      'boba',
      'eskrim',
      'es krim',
      'chiki',
      'cilok',
      'seblak',
    ],
    'Transportasi': [
      'transport',
      'transportasi',
      'bensin',
      'bbm',
      'pertalite',
      'pertamax',
      'parkir',
      'tol',
      'ojek',
      'ojol',
      'kereta',
      'busway',
      'angkot',
      'servis motor',
      'cuci motor',
      'taksi',
      'taxi',
    ],
    'Belanja': [
      'belanja',
      'beli baju',
      'sepatu',
      'tas',
      'skincare',
      'sabun',
      'shampoo',
      'detergen',
      'checkout',
      'co ',
      'elektronik',
      'buku',
      'alat tulis',
      'groceries',
      'supermarket',
      'minimarket',
    ],
    'Tagihan': [
      'tagihan',
      'listrik',
      'token',
      'air',
      'wifi',
      'internet',
      'pulsa',
      'paket data',
      'kuota',
      'kos',
      'kost',
      'kontrakan',
      'cicilan',
      'bpjs',
      'asuransi',
      'pajak',
      'langganan',
      'iuran',
    ],
    'Keluarga': [
      'keluarga',
      'ayah',
      'ibu',
      'mama',
      'papa',
      'bapak',
      'emak',
      'ortu',
      'orang tua',
      'orangtua',
      'adik',
      'adek',
      'kakak',
      'istri',
      'suami',
      'anak',
      'nenek',
      'kakek',
      'saudara',
      'ponakan',
    ],
  };

  static const Map<String, List<String>> _incomeCategoryKeywords = {
    'Gaji': ['gaji', 'gajian', 'salary', 'upah', 'honor', 'bulanan'],
    'Bonus': [
      'bonus',
      'thr',
      'insentif',
      'komisi',
      'hadiah',
      'angpao',
      'cashback',
      'tip',
    ],
  };

  ParseResult parse({
    required String rawInput,
    required List<Wallet> wallets,
    required List<Category> categories,
    List<MerchantRule> merchantRules = const [],
    DateTime? referenceDate,
  }) {
    final trimmed = rawInput.trim();
    final now = referenceDate ?? DateTime.now();

    if (trimmed.isEmpty) {
      return ParseResult(
        intent: ParseIntent.unknown,
        source: ParseSource.localRegex,
        rawInput: rawInput,
        warningMessage: 'Masukkan catatan transaksi atau pertanyaan keuangan.',
      );
    }

    // 1. Detect Q&A intent first
    final query = _tryParseQuery(
      trimmed,
      wallets: wallets,
      categories: categories,
    );
    if (query != null) {
      return ParseResult(
        intent: ParseIntent.queryFinance,
        query: query,
        source: ParseSource.localRegex,
        rawInput: rawInput,
      );
    }

    // 2. Otherwise parse one or more transactions
    final segments = _splitIntoSegments(trimmed);
    final sharedDate = _extractDate(trimmed, now);
    final transactions = <ParsedTransaction>[];

    for (final segment in segments) {
      final parsed = _parseSingleSegment(
        segment,
        wallets: wallets,
        categories: categories,
        merchantRules: merchantRules,
        fallbackDate: sharedDate,
        now: now,
      );
      if (parsed != null) {
        transactions.add(parsed);
      }
    }

    if (transactions.isEmpty) {
      return ParseResult(
        intent: ParseIntent.unknown,
        source: ParseSource.localRegex,
        rawInput: rawInput,
        warningMessage:
            'Nominal belum terdeteksi. Contoh: "Jajan 15 ribu indomaret" atau "Gajian 5jt masuk bca".',
      );
    }

    return ParseResult(
      intent: ParseIntent.addTransactions,
      transactions: transactions,
      source: ParseSource.localRegex,
      rawInput: rawInput,
    );
  }

  // ---------------------------------------------------------------------------
  // Q&A Query Detection
  // ---------------------------------------------------------------------------

  FinanceQuery? _tryParseQuery(
    String input, {
    required List<Wallet> wallets,
    required List<Category> categories,
  }) {
    final lower = input.toLowerCase();

    final isAffordability = RegExp(
      r'\b(aman\s*(gak|ga|nggak|ngga|tidak|kah)?|cukup\s*(gak|ga|nggak|ngga)?|boleh\s*(gak|ga|nggak)?|bisa\s*(gak|ga|nggak)?\s*beli)\b',
    ).hasMatch(lower);

    if (isAffordability &&
        !lower.contains('aman jajan hari ini berapa') &&
        !lower.contains('berapa aman jajan')) {
      final amount = _extractAmount(lower);
      if (amount != null && amount > 0) {
        final item = _extractAffordabilityItem(input);
        return FinanceQuery(
          queryType: FinanceQueryType.affordabilityCheck,
          amountToCheck: amount,
          itemName: item,
          timeframe: QueryTimeframe.today,
          rawQuestion: input,
        );
      }
    }

    final hasQuestionCue = lower.contains('?') ||
        RegExp(
          r'\b(berapa|brp|gimana|bagaimana|cek|sisa|total|habis|abis|keluar|boros|terbesar|terbanyak|evaluasi|kesehatan\s*keuangan|pengeluaran\s*penting)\b',
        ).hasMatch(lower);

    if (!hasQuestionCue) return null;

    final isEvaluationQuestion = RegExp(
      r'(evaluasi|kesehatan\s*keuangan|pengeluaran\s*penting|rekomendasi\s*budget|saran\s*budget|gimana\s*keuangan)',
    ).hasMatch(lower);
    if (isEvaluationQuestion) {
      return FinanceQuery(
        queryType: FinanceQueryType.budgetEvaluation,
        timeframe: _extractTimeframe(lower),
        rawQuestion: input,
      );
    }

    // Avoid treating clear transaction statements like "cek listrik 200rb" as query
    // unless query phrases are unmistakably present.
    final isSafeSpendQuestion = RegExp(
      r'(aman\s*jajan|sisa\s*budget|jatah\s*(jajan|harian)|budget\s*hari\s*ini)',
    ).hasMatch(lower);
    if (isSafeSpendQuestion) {
      return FinanceQuery(
        queryType: FinanceQueryType.safeSpendToday,
        timeframe: QueryTimeframe.today,
        rawQuestion: input,
      );
    }

    final isBalanceQuestion =
        RegExp(r'\b(saldo|uang\s*di|duit\s*di)\b').hasMatch(lower) &&
            !RegExp(r'\b(isi\s*saldo|top\s*up|topup)\b').hasMatch(lower);
    if (isBalanceQuestion) {
      final wallet = _findMentionedWallets(lower, wallets).firstOrNull;
      return FinanceQuery(
        queryType: FinanceQueryType.walletBalance,
        walletName: wallet?.name,
        timeframe: QueryTimeframe.allTime,
        rawQuestion: input,
      );
    }

    final isTopCategories = RegExp(
      r'\b(paling\s*boros|terbesar|terbanyak|top\s*kategori|kategori\s*terbesar)\b',
    ).hasMatch(lower);
    if (isTopCategories) {
      return FinanceQuery(
        queryType: FinanceQueryType.topCategories,
        timeframe: _extractTimeframe(lower),
        rawQuestion: input,
      );
    }

    final isIncomeQuestion = RegExp(
      r'\b(pemasukan|income|uang\s*masuk|gaji|pendapatan)\b',
    ).hasMatch(lower) &&
        RegExp(r'\b(berapa|brp|total)\b').hasMatch(lower);
    if (isIncomeQuestion) {
      return FinanceQuery(
        queryType: FinanceQueryType.totalIncome,
        timeframe: _extractTimeframe(lower),
        rawQuestion: input,
      );
    }

    final isSpendQuestion = RegExp(
      r'\b(habis|abis|pengeluaran|keluar|spend|belanja|jajan|makan|transport|tagihan|keluarga)\b',
    ).hasMatch(lower) &&
        (lower.contains('?') || RegExp(r'\b(berapa|brp|total)\b').hasMatch(lower));

    if (isSpendQuestion) {
      final matchedCategory = _matchCategoryInQuery(lower, categories);
      return FinanceQuery(
        queryType: matchedCategory != null
            ? FinanceQueryType.categorySpend
            : FinanceQueryType.totalSpend,
        categoryName: matchedCategory,
        timeframe: _extractTimeframe(lower),
        rawQuestion: input,
      );
    }

    return null;
  }

  QueryTimeframe _extractTimeframe(String lower) {
    if (RegExp(r'\b(bulan\s*lalu|bulan\s*kemarin|bulan\s*kemaren)\b')
        .hasMatch(lower)) {
      return QueryTimeframe.lastMonth;
    }
    if (RegExp(r'\b(hari\s*ini|today)\b').hasMatch(lower)) {
      return QueryTimeframe.today;
    }
    if (RegExp(r'\b(kemarin|kemaren|yesterday)\b').hasMatch(lower)) {
      return QueryTimeframe.yesterday;
    }
    if (RegExp(r'\b(minggu\s*ini|pekan\s*ini|7\s*hari)\b').hasMatch(lower)) {
      return QueryTimeframe.thisWeek;
    }
    if (RegExp(r'\b(bulan\s*ini|sebulan)\b').hasMatch(lower)) {
      return QueryTimeframe.thisMonth;
    }
    return QueryTimeframe.thisMonth;
  }

  String? _matchCategoryInQuery(String lower, List<Category> categories) {
    final expenseCats =
        categories.where((c) => c.type == CategoryType.expense).toList();
    for (final cat in expenseCats) {
      if (lower.contains(cat.name.toLowerCase())) {
        return cat.name;
      }
    }
    for (final entry in _expenseCategoryKeywords.entries) {
      for (final kw in entry.value) {
        if (lower.contains(kw)) {
          return _resolveCategoryName(entry.key, expenseCats);
        }
      }
    }
    return null;
  }

  String? _extractAffordabilityItem(String input) {
    final match = RegExp(
      r'(?:beli|buat|untuk|jajan|bayar)\s+([a-zA-Z\s]+?)(?:\s+\d|\s+rp|\?|$)',
      caseSensitive: false,
    ).firstMatch(input);
    final candidate = match?.group(1)?.trim();
    if (candidate == null || candidate.isEmpty) return null;
    return candidate;
  }

  // ---------------------------------------------------------------------------
  // Multi-Transaction Splitting
  // ---------------------------------------------------------------------------

  List<String> _splitIntoSegments(String input) {
    // Replace unambiguous separators first, while preserving decimal commas (e.g. 1,5jt)
    final normalized = input
        .replaceAll('\r\n', '\n')
        .replaceAll(';', '\n')
        .replaceAll(' + ', '\n');

    final roughLines = normalized
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final result = <String>[];
    for (final line in roughLines) {
      // Split by comma (only when NOT between two digits like 1,5jt) or conjunctions
      final candidateParts = line
          .split(
            RegExp(
              r'(?<!\d),(?!\d)|\s+(?:sama|trus|terus|lalu|dan)\s+',
              caseSensitive: false,
            ),
          )
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();

      if (candidateParts.length <= 1) {
        result.add(line);
        continue;
      }

      // Only accept split if multiple parts carry their own monetary amounts
      final partsWithAmount =
          candidateParts.where((part) => _extractAmount(part.toLowerCase()) != null).length;
      if (partsWithAmount >= 2) {
        result.addAll(candidateParts);
      } else {
        result.add(line);
      }
    }

    return result;
  }

  // ---------------------------------------------------------------------------
  // Single Transaction Segment Parsing
  // ---------------------------------------------------------------------------

  ParsedTransaction? _parseSingleSegment(
    String segment, {
    required List<Wallet> wallets,
    required List<Category> categories,
    required List<MerchantRule> merchantRules,
    required DateTime fallbackDate,
    required DateTime now,
  }) {
    final lower = segment.toLowerCase();
    final amount = _extractAmount(lower);
    if (amount == null || amount <= 0) return null;

    final date = _hasDateKeyword(lower) ? _extractDate(lower, now) : fallbackDate;
    final defaultWallet = _getDefaultWallet(wallets);
    final mentionedWallets = _findMentionedWallets(lower, wallets);

    // 1. Check internal transfer (e.g. "topup gopay 200rb dari bca", "tarik tunai bca 500rb")
    final transferMatch = _detectInternalTransfer(
      lower,
      wallets: wallets,
      mentionedWallets: mentionedWallets,
      defaultWallet: defaultWallet,
    );

    if (transferMatch != null) {
      return ParsedTransaction(
        type: TransactionType.transfer,
        amount: amount,
        categoryName: null,
        walletName: transferMatch.source.name,
        destinationWalletName: transferMatch.destination.name,
        merchant: null,
        note: _buildCleanNote(segment),
        date: date,
        confidence: 0.92,
        isInternalTransfer: true,
        originalCategoryName: null,
      );
    }

    // 2. Check income vs expense
    final isIncome = _isIncomeStatement(lower);
    final txType = isIncome ? TransactionType.income : TransactionType.expense;

    // 3. Extract merchant & apply user's auto-learned merchant rules first
    final merchant = _extractMerchant(lower, merchantRules: merchantRules);
    final matchedRule = _findMatchingRule(lower, merchant, merchantRules);

    String walletName = mentionedWallets.isNotEmpty
        ? mentionedWallets.first.name
        : defaultWallet.name;
    String? categoryName;

    if (matchedRule != null) {
      final cat = categories.where((c) => c.id == matchedRule.categoryId).firstOrNull;
      if (cat != null &&
          ((txType == TransactionType.expense && cat.type == CategoryType.expense) ||
              (txType == TransactionType.income && cat.type == CategoryType.income))) {
        categoryName = cat.name;
      }
      if (mentionedWallets.isEmpty && matchedRule.walletId != null) {
        final ruleWallet =
            wallets.where((w) => w.id == matchedRule.walletId).firstOrNull;
        if (ruleWallet != null) {
          walletName = ruleWallet.name;
        }
      }
    }

    // 4. Fallback category resolution from known merchants & keywords
    categoryName ??= _detectCategory(
      lower,
      type: txType,
      merchant: merchant,
      categories: categories,
    );

    return ParsedTransaction(
      type: txType,
      amount: amount,
      categoryName: categoryName,
      walletName: walletName,
      destinationWalletName: null,
      merchant: merchant,
      note: _buildCleanNote(segment),
      date: date,
      confidence: matchedRule != null ? 0.95 : 0.85,
      isInternalTransfer: false,
      originalCategoryName: categoryName,
    );
  }

  // ---------------------------------------------------------------------------
  // Amount Extraction (Indonesian casual formats)
  // ---------------------------------------------------------------------------

  int? _extractAmount(String lower) {
    // Slang shortcuts
    if (RegExp(r'\bsetengah\s*juta\b').hasMatch(lower)) return 500000;

    // Compound: e.g. "1jt 500rb", "2 juta 250 ribu"
    final compound = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(?:jt|juta)\s*(\d+(?:[.,]\d+)?)\s*(?:rb|ribu|k)\b',
    ).firstMatch(lower);
    if (compound != null) {
      final jt = _parseDecimal(compound.group(1)!) * 1000000;
      final rb = _parseDecimal(compound.group(2)!) * 1000;
      return (jt + rb).round();
    }

    // Explicit unit: jt / juta / rb / ribu / k
    final unitMatch = RegExp(
      r'(?:rp\.?\s*)?(\d+(?:[.,]\d+)?)\s*(jt|juta|rb|ribu|k)\b',
    ).firstMatch(lower);
    if (unitMatch != null) {
      final number = _parseDecimal(unitMatch.group(1)!);
      final unit = unitMatch.group(2)!;
      if (unit == 'jt' || unit == 'juta') {
        return (number * 1000000).round();
      }
      return (number * 1000).round();
    }

    // Slang words
    if (RegExp(r'\bgoban\b').hasMatch(lower)) return 50000;
    if (RegExp(r'\bceban\b').hasMatch(lower)) return 10000;
    if (RegExp(r'\bgoceng\b').hasMatch(lower)) return 5000;
    if (RegExp(r'\bseceng\b').hasMatch(lower)) return 1000;

    // Rp-prefixed or dot-grouped numbers: Rp15.000, 1.500.000, 25000
    final rpOrGrouped = RegExp(
      r'rp\.?\s*(\d{1,3}(?:\.\d{3})+|\d+)',
    ).firstMatch(lower);
    if (rpOrGrouped != null) {
      final digits = rpOrGrouped.group(1)!.replaceAll('.', '');
      return int.tryParse(digits);
    }

    final dotGrouped = RegExp(r'\b(\d{1,3}(?:\.\d{3})+)\b').firstMatch(lower);
    if (dotGrouped != null) {
      final digits = dotGrouped.group(1)!.replaceAll('.', '');
      return int.tryParse(digits);
    }

    // Plain integer >= 500 (avoid capturing "2 hari lalu" or dates like "13")
    final plainMatches = RegExp(r'\b(\d{3,10})\b').allMatches(lower);
    for (final m in plainMatches) {
      final value = int.tryParse(m.group(1)!);
      if (value != null && value >= 500) {
        return value;
      }
    }

    return null;
  }

  double _parseDecimal(String raw) {
    // If string looks like Indonesian thousands (e.g. "15.000") vs decimal ("1,5" or "1.5")
    if (RegExp(r'^\d{1,3}\.\d{3}$').hasMatch(raw)) {
      return double.tryParse(raw.replaceAll('.', '')) ?? 0;
    }
    return double.tryParse(raw.replaceAll(',', '.')) ?? 0;
  }

  // ---------------------------------------------------------------------------
  // Date Extraction
  // ---------------------------------------------------------------------------

  bool _hasDateKeyword(String lower) {
    return RegExp(
      r'\b(kemarin|kemaren|kmrn|hari\s*ini|tadi|barusan|\d+\s*hari\s*(?:yang\s*)?lalu)\b',
    ).hasMatch(lower);
  }

  DateTime _extractDate(String lower, DateTime now) {
    if (RegExp(r'\b(kemarin|kemaren|kmrn)\b').hasMatch(lower)) {
      return now.subtract(const Duration(days: 1));
    }
    final daysAgo = RegExp(r'(\d+)\s*hari\s*(?:yang\s*)?lalu').firstMatch(lower);
    if (daysAgo != null) {
      final count = int.tryParse(daysAgo.group(1)!) ?? 0;
      if (count > 0 && count <= 365) {
        return now.subtract(Duration(days: count));
      }
    }
    return now;
  }

  // ---------------------------------------------------------------------------
  // Wallet & Internal Transfer Detection
  // ---------------------------------------------------------------------------

  Wallet _getDefaultWallet(List<Wallet> wallets) {
    return wallets.where((w) => w.isDefault).firstOrNull ??
        wallets.firstOrNull ??
        Wallet(
          id: 1,
          name: 'Cash',
          type: WalletType.cash,
          balance: 0,
          iconName: 'payments',
          colorHex: 0xFF0F766E,
          isDefault: true,
          createdAt: DateTime.now(),
        );
  }

  List<Wallet> _findMentionedWallets(String lower, List<Wallet> wallets) {
    final found = <(int index, Wallet wallet)>[];
    for (final wallet in wallets) {
      final aliases = <String>[wallet.name.toLowerCase()];
      if (wallet.name.toLowerCase() == 'cash') {
        aliases.addAll(['tunai', 'uang tunai']);
      } else if (wallet.name.toLowerCase() == 'gopay') {
        aliases.add('go pay');
      }

      int? earliest;
      for (final alias in aliases) {
        final match = RegExp('\\b${RegExp.escape(alias)}\\b').firstMatch(lower);
        if (match != null && (earliest == null || match.start < earliest)) {
          earliest = match.start;
        }
      }
      if (earliest != null) {
        found.add((earliest, wallet));
      }
    }
    found.sort((a, b) => a.$1.compareTo(b.$1));
    return found.map((e) => e.$2).toList();
  }

  ({Wallet source, Wallet destination})? _detectInternalTransfer(
    String lower, {
    required List<Wallet> wallets,
    required List<Wallet> mentionedWallets,
    required Wallet defaultWallet,
  }) {
    final cashWallet =
        wallets.where((w) => w.type == WalletType.cash).firstOrNull ??
            defaultWallet;
    final bankWallet =
        wallets.where((w) => w.type == WalletType.bank).firstOrNull;

    // 1. "tarik tunai bca 500rb" -> source: BCA, dest: Cash
    if (RegExp(r'\b(tarik\s*tunai|ambil\s*uang|atm)\b').hasMatch(lower)) {
      final src = mentionedWallets
              .where((w) => w.id != cashWallet.id)
              .firstOrNull ??
          bankWallet;
      if (src != null && src.id != cashWallet.id) {
        return (source: src, destination: cashWallet);
      }
    }

    // 2. "setor tunai ke bca 500rb" -> source: Cash, dest: BCA
    if (RegExp(r'\bsetor\s*tunai\b').hasMatch(lower)) {
      final dest = mentionedWallets
              .where((w) => w.id != cashWallet.id)
              .firstOrNull ??
          bankWallet;
      if (dest != null && dest.id != cashWallet.id) {
        return (source: cashWallet, destination: dest);
      }
    }

    final isTopUp =
        RegExp(r'\b(top\s*up|topup|isi\s*saldo)\b').hasMatch(lower);
    final isTransferVerb = RegExp(
      r'\b(transfer|trasnfer|tranfer|trf|tf|pindah|pindahin|geser)\b',
    ).hasMatch(lower);

    // 3. Explicit 2-wallet transfer / topup
    if ((isTopUp || isTransferVerb) && mentionedWallets.length >= 2) {
      final fromWallet = _findWalletAfterPreposition(lower, 'dari', wallets);
      final toWallet = _findWalletAfterPreposition(lower, 'ke', wallets);

      if (fromWallet != null && toWallet != null && fromWallet.id != toWallet.id) {
        return (source: fromWallet, destination: toWallet);
      }
      if (fromWallet != null) {
        final other =
            mentionedWallets.firstWhere((w) => w.id != fromWallet.id);
        return (source: fromWallet, destination: other);
      }
      if (toWallet != null) {
        final other = mentionedWallets.firstWhere((w) => w.id != toWallet.id);
        return (source: other, destination: toWallet);
      }
      // If "topup gopay bca" -> first wallet after topup is destination
      if (isTopUp) {
        return (source: mentionedWallets[1], destination: mentionedWallets[0]);
      }
      // Default order: "transfer bca gopay" -> source first, destination second
      return (source: mentionedWallets[0], destination: mentionedWallets[1]);
    }

    // 4. Single-wallet topup: "topup gopay 100rb" -> source: bank/default, dest: GoPay
    if (isTopUp && mentionedWallets.length == 1) {
      final dest = mentionedWallets.first;
      final src = (bankWallet != null && bankWallet.id != dest.id)
          ? bankWallet
          : wallets.where((w) => w.id != dest.id).firstOrNull;
      if (src != null) {
        return (source: src, destination: dest);
      }
    }

    return null;
  }

  Wallet? _findWalletAfterPreposition(
    String lower,
    String prep,
    List<Wallet> wallets,
  ) {
    for (final wallet in wallets) {
      final pattern = RegExp(
        '\\b$prep\\s+(?:dompet\\s+|rek\\s+|rekening\\s+)?${RegExp.escape(wallet.name.toLowerCase())}\\b',
      );
      if (pattern.hasMatch(lower)) {
        return wallet;
      }
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Income, Merchant, Rules & Category Detection
  // ---------------------------------------------------------------------------

  bool _isIncomeStatement(String lower) {
    // Outgoing transfer to people is expense, NOT income
    if (RegExp(r'\b(transfer|trasnfer|tranfer|trf|tf|kirim)\b').hasMatch(lower) &&
        !RegExp(r'\b(terima|dapat|dapet|masuk|dari)\b').hasMatch(lower)) {
      return false;
    }
    return RegExp(
      r'\b(gaji|gajian|bonus|thr|pemasukan|income|dapet|dapat|terima|uang\s*masuk|masuk\s+(?:ke\s+)?(?:bca|cash|gopay|rekening|dompet)|refund|cashback|komisi|freelance|dibayar)\b',
    ).hasMatch(lower);
  }

  String? _extractMerchant(
    String lower, {
    required List<MerchantRule> merchantRules,
  }) {
    // Check learned rules first (longest match wins)
    final sortedRules = [...merchantRules]
      ..sort((a, b) => b.pattern.length.compareTo(a.pattern.length));
    for (final rule in sortedRules) {
      if (rule.pattern.isNotEmpty && lower.contains(rule.pattern.toLowerCase())) {
        return rule.pattern.toLowerCase();
      }
    }

    // Check known Indonesian merchants (longest match wins)
    final sortedMerchants = _knownMerchants.keys.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    for (final merchant in sortedMerchants) {
      if (RegExp('\\b${RegExp.escape(merchant)}\\b').hasMatch(lower)) {
        return merchant;
      }
    }

    // Try capturing merchant after "di <word>" (excluding date/wallet filler)
    final diMatch = RegExp(
      r'\bdi\s+([a-z0-9][a-z0-9\s]{1,22}?)(?=\s+(?:pakai|pake|via|dari|kemarin|kemaren|hari|rp|\d)|$)',
    ).firstMatch(lower);
    if (diMatch != null) {
      final candidate = diMatch.group(1)?.trim();
      if (candidate != null &&
          candidate.length >= 2 &&
          !const {'cash', 'bca', 'gopay', 'rumah', 'kantor', 'sini'}
              .contains(candidate)) {
        return candidate;
      }
    }

    return null;
  }

  MerchantRule? _findMatchingRule(
    String lower,
    String? merchant,
    List<MerchantRule> rules,
  ) {
    if (rules.isEmpty) return null;
    final sorted = [...rules]
      ..sort((a, b) => b.pattern.length.compareTo(a.pattern.length));

    if (merchant != null) {
      for (final rule in sorted) {
        if (rule.pattern.toLowerCase() == merchant.toLowerCase()) {
          return rule;
        }
      }
    }
    for (final rule in sorted) {
      if (rule.pattern.isNotEmpty && lower.contains(rule.pattern.toLowerCase())) {
        return rule;
      }
    }
    return null;
  }

  String _detectCategory(
    String lower, {
    required TransactionType type,
    required String? merchant,
    required List<Category> categories,
  }) {
    final targetCatType = type == TransactionType.income
        ? CategoryType.income
        : CategoryType.expense;
    final scopedCats =
        categories.where((c) => c.type == targetCatType).toList();

    if (type == TransactionType.income) {
      for (final entry in _incomeCategoryKeywords.entries) {
        for (final kw in entry.value) {
          if (lower.contains(kw)) {
            return _resolveCategoryName(entry.key, scopedCats);
          }
        }
      }
      return _resolveCategoryName('Lainnya', scopedCats);
    }

    // Expense: check keyword matches first (so explicit words like "jajan" or "makan" beat generic merchant)
    for (final entry in _expenseCategoryKeywords.entries) {
      for (final kw in entry.value) {
        if (lower.contains(kw)) {
          return _resolveCategoryName(entry.key, scopedCats);
        }
      }
    }

    // Fallback to known merchant default category
    if (merchant != null && _knownMerchants.containsKey(merchant)) {
      return _resolveCategoryName(_knownMerchants[merchant]!, scopedCats);
    }

    return _resolveCategoryName('Lainnya', scopedCats);
  }

  String _resolveCategoryName(String preferred, List<Category> categories) {
    final exact = categories
        .where((c) => c.name.toLowerCase() == preferred.toLowerCase())
        .firstOrNull;
    if (exact != null) return exact.name;
    return categories.lastOrNull?.name ?? preferred;
  }

  String _buildCleanNote(String segment) {
    final trimmed = segment.trim();
    if (trimmed.isEmpty) return '';
    return trimmed[0].toUpperCase() + trimmed.substring(1);
  }
}
