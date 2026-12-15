import 'package:dio/dio.dart';

import 'package:finlog/core/models/category.dart';
import 'package:finlog/core/models/merchant_rule.dart';
import 'package:finlog/core/models/wallet.dart';
import 'package:finlog/features/parser/local_regex_parser.dart';
import 'package:finlog/features/parser/models/parse_models.dart';

class AiParserService {
  AiParserService({
    Dio? dio,
    LocalRegexParser? localParser,
    String? apiBaseUrl,
    String? anonKey,
  })  : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 6),
                receiveTimeout: const Duration(seconds: 10),
                headers: const {'Content-Type': 'application/json'},
              ),
            ),
        _localParser = localParser ?? const LocalRegexParser(),
        _apiBaseUrl =
            apiBaseUrl ?? const String.fromEnvironment('API_BASE_URL'),
        _anonKey =
            anonKey ?? const String.fromEnvironment('SUPABASE_ANON_KEY');

  final Dio _dio;
  final LocalRegexParser _localParser;
  final String _apiBaseUrl;
  final String _anonKey;

  bool get isRemoteConfigured => _apiBaseUrl.trim().isNotEmpty;

  String get _endpointUrl {
    var base = _apiBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (base.endsWith('/parse-finance')) {
      return base;
    }
    final subpathMatch = RegExp(
      r'/(rest|auth|storage|realtime)/v1(?:/.*)?$',
      caseSensitive: false,
    ).firstMatch(base);
    if (subpathMatch != null && subpathMatch.start > 0) {
      base = base.substring(0, subpathMatch.start);
    }
    return '$base/functions/v1/parse-finance';
  }

  /// Parses [rawInput] via the configured backend AI proxy and automatically
  /// falls back to [LocalRegexParser] when offline, unconfigured, or on error.
  Future<ParseResult> parse({
    required String rawInput,
    required List<Wallet> wallets,
    required List<Category> categories,
    List<MerchantRule> merchantRules = const [],
    DateTime? referenceDate,
  }) async {
    final now = referenceDate ?? DateTime.now();
    final defaultWalletName =
        wallets.where((w) => w.isDefault).firstOrNull?.name ??
            wallets.firstOrNull?.name ??
            'Cash';

    if (!isRemoteConfigured) {
      return _localParser.parse(
        rawInput: rawInput,
        wallets: wallets,
        categories: categories,
        merchantRules: merchantRules,
        referenceDate: now,
      );
    }

    try {
      final categoryNameById = {
        for (final c in categories)
          if (c.id != null) c.id!: c.name,
      };
      final walletNameById = {
        for (final w in wallets)
          if (w.id != null) w.id!: w.name,
      };

      final payload = {
        'input': rawInput,
        'currentDate': now.toIso8601String(),
        'wallets': wallets.map((w) => w.name).toList(),
        'walletTypes': {
          for (final w in wallets) w.name: w.type.value,
        },
        'categories': {
          'expense': categories
              .where((c) => c.type == CategoryType.expense)
              .map((c) => c.name)
              .toList(),
          'income': categories
              .where((c) => c.type == CategoryType.income)
              .map((c) => c.name)
              .toList(),
        },
        'merchantRules': merchantRules
            .map(
              (r) => {
                'pattern': r.pattern,
                'category': categoryNameById[r.categoryId],
                if (r.walletId != null) 'wallet': walletNameById[r.walletId],
              },
            )
            .toList(),
      };

      final headers = <String, String>{};
      if (_anonKey.trim().isNotEmpty) {
        headers['Authorization'] = 'Bearer ${_anonKey.trim()}';
        headers['apikey'] = _anonKey.trim();
      }

      final response = await _dio.post<dynamic>(
        _endpointUrl,
        data: payload,
        options: Options(headers: headers),
      );

      final data = response.data;
      if (response.statusCode == 200 && data is Map<String, dynamic>) {
        final parsed = ParseResult.fromJson(
          data,
          rawInput: rawInput,
          fallbackDate: now,
          defaultWalletName: defaultWalletName,
          source: ParseSource.ai,
        );
        if (parsed.hasTransactions || parsed.isQuery || parsed.isEdit) {
          return parsed;
        }
      }
    } catch (_) {
      // Silently fall back to offline regex parser for zero-friction UX.
    }

    return _localParser.parse(
      rawInput: rawInput,
      wallets: wallets,
      categories: categories,
      merchantRules: merchantRules,
      referenceDate: now,
    );
  }
}
