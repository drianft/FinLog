# Graph Report - FinLog  (2026-12-22)

## Corpus Check
- 143 files · ~59,454 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 58 file(s) not represented in the graph (top: .xml 12, (none) 8, .xcconfig 8)
- WARNING: 58 of 201 files seen (29%) have no supported extractor and are missing from this graph entirely. It may look complete while representing only part of the codebase.

## Summary
- 1513 nodes · 2018 edges · 73 communities (63 shown, 10 thin omitted)
- Extraction: 96% EXTRACTED · 4% INFERRED · 0% AMBIGUOUS · INFERRED: 76 edges (avg confidence: 0.93)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- Finance Providers
- Excel Finance Service
- Parse Models
- Generated Plugin Registrant
- Modul Readme
- Finance Repository
- App Database
- Budget Evaluator
- Web Local Finance Repository
- Transaction History Section
- Finlog Logo
- Local Regex Parser
- Excel Transfer Sheet
- My Application
- Supabase Finance Repository
- Build Android
- Modul Pubspec
- Build Ios
- Transaction Confirm Card
- Splash Screen
- Safe Spend Card
- Edit Confirm Card
- Calendar Screen
- Calendar Screen
- Wallet Carousel
- Ikon android
- Modul Main
- Auth Providers
- Safe Spend Calculator
- Summary Screen
- Finance Qa Service
- Ai Parser Service
- Transaction Model
- Auth Screen
- Safe Spend Card
- Modul Wallet
- Budget Evaluator Test
- Currency Formatter
- Home Screen
- Finance Providers
- Chat Input Bar
- Excel Transfer Test
- Win32 Window
- Modul Utils
- Win32 Window
- Seed Data
- Budget Evaluation Card
- Win32 Window
- Budget Settings
- Merchant Rule
- Transaction History Section
- Ikon macos
- Flutter Window
- Ikon ios
- Edit Command Matcher
- Modul Index
- Win32 Window
- Flutter Window
- Win32 Window
- Rupiah Text
- Qa Bubble Card
- Finance Providers
- App Shell
- Analysis Options
- Modul Manifest
- Main Activity
- Database Initializer Stub

## God Nodes (most connected - your core abstractions)
1. `_` - 47 edges
2. `_` - 30 edges
3. `FinLog` - 28 edges
4. `Win32Window` - 27 edges
5. `_` - 23 edges
6. `_` - 18 edges
7. `_` - 18 edges
8. `dependencies` - 17 edges
9. `_` - 13 edges
10. `appDatabaseProvider` - 13 edges

## Surprising Connections (you probably didn't know these)
- `ChatInputBar` --references--> `ChatInputBar`  [INFERRED]
  README.md → lib/features/transactions/widgets/chat_input_bar.dart
- `TransactionHistorySection` --references--> `TransactionHistorySection`  [INFERRED]
  README.md → lib/features/transactions/widgets/transaction_history_section.dart
- `iOS app icon 1024x1024@1x (teal wallet with rising arrow)` --semantically_similar_to--> `Android adaptive icon foreground hdpi (teal wallet with rising arrow)`  [INFERRED] [semantically similar]
  ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png → android/app/src/main/res/drawable-hdpi/ic_launcher_foreground.png
- `iOS app icon 20x20@1x (teal wallet with rising arrow)` --semantically_similar_to--> `Android adaptive icon foreground hdpi (teal wallet with rising arrow)`  [INFERRED] [semantically similar]
  ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@1x.png → android/app/src/main/res/drawable-hdpi/ic_launcher_foreground.png
- `iOS app icon 20x20@2x (teal wallet with rising arrow)` --semantically_similar_to--> `Android adaptive icon foreground hdpi (teal wallet with rising arrow)`  [INFERRED] [semantically similar]
  ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@2x.png → android/app/src/main/res/drawable-hdpi/ic_launcher_foreground.png

## Import Cycles
- None detected.

## Communities (73 total, 10 thin omitted)

### Community 0 - "Finance Providers"
Cohesion: 0.02
Nodes (92): action, addWallet, affectedCount, budgetEvaluation, budgetSettings, BulkEditResult, categories, categoriesFor (+84 more)

### Community 1 - "Excel Finance Service"
Cohesion: 0.03
Nodes (65): amount, categoryCol, _cellAsString, _cellAt, closingBalance, _ColumnMap, date, dateCol (+57 more)

### Community 2 - "Parse Models"
Cohesion: 0.03
Nodes (59): action, amount, amountToCheck, categoryName, _cleanStr, confidence, copyWith, date (+51 more)

### Community 3 - "Generated Plugin Registrant"
Cohesion: 0.05
Nodes (19): app_links, Cocoa, file_picker_darwin, Flutter, FlutterMacOS, Foundation, AppDelegate, SceneDelegate (+11 more)

### Community 4 - "Modul Readme"
Cohesion: 0.07
Nodes (43): iOS Launch Screen, Xcode, FinanceQaService, AiParserService, LocalRegexParser, EditCommandMatcher, EditConfirmCard, TransactionConfirmCard (+35 more)

### Community 5 - "Finance Repository"
Cohesion: 0.05
Nodes (40): category, CategoryBreakdown, close, countTransactions, deleteMerchantRule, deleteTransaction, deleteTransactions, deleteWallet (+32 more)

### Community 6 - "App Database"
Cohesion: 0.05
Nodes (35): AppDatabase, _applyBalanceDelta, close, countTransactions, customPath, databaseFactoryOverride, _db, _dbName (+27 more)

### Community 7 - "Budget Evaluator"
Cohesion: 0.05
Nodes (37): _, BudgetEvaluator, BudgetHealthStatus, BudgetRecommendation, _buildInsights, _buildRecommendation, essentialBreakdown, essentialExpense (+29 more)

### Community 8 - "Web Local Finance Repository"
Cohesion: 0.05
Nodes (37): _adjustWallet, _applyBalanceDelta, _budgetSettings, _categories, close, countTransactions, deleteMerchantRule, deleteTransaction (+29 more)

### Community 9 - "Transaction History Section"
Cohesion: 0.05
Nodes (37): _amountController, build, cat, _categoryId, createState, _date, _destinationWalletId, destWallet (+29 more)

### Community 10 - "Finlog Logo"
Cohesion: 0.06
Nodes (30): _, AppIcons, AppTheme, expenseRed, fromName, incomeGreen, light, primarySeed (+22 more)

### Community 11 - "Local Regex Parser"
Cohesion: 0.06
Nodes (32): _buildCleanNote, _buildEditSummary, _detectCategory, _expenseCategoryKeywords, _extractAffordabilityItem, _extractAmount, _extractDate, _extractMerchant (+24 more)

### Community 12 - "Excel Transfer Sheet"
Cohesion: 0.06
Nodes (29): ImportExecutionResult, ExcelImportPreview, ImportCategoryMode, build, _busy, bytes, _categoryMode, color (+21 more)

### Community 13 - "My Application"
Cohesion: 0.08
Nodes (14): fl_register_plugins(), main(), first_frame_cb(), my_application_activate(), my_application_class_init(), my_application_dispose(), my_application_init(), my_application_local_command_line() (+6 more)

### Community 14 - "Supabase Finance Repository"
Cohesion: 0.06
Nodes (28): _client, close, countTransactions, deleteMerchantRule, deleteTransaction, deleteTransactions, deleteWallet, _ensureSeeded (+20 more)

### Community 15 - "Build Android"
Cohesion: 0.06
Nodes (30): name, runs-on, steps, concurrency, cancel-in-progress, group, GH_TOKEN, jobs (+22 more)

### Community 16 - "Modul Pubspec"
Cohesion: 0.06
Nodes (30): dependencies, cupertino_icons, dio, excel, file_picker, flutter, flutter_riverpod, go_router (+22 more)

### Community 17 - "Build Ios"
Cohesion: 0.07
Nodes (28): name, runs-on, steps, concurrency, cancel-in-progress, group, GH_TOKEN, jobs (+20 more)

### Community 18 - "Transaction Confirm Card"
Cohesion: 0.08
Nodes (25): ParsedTransaction, accent, build, canRemove, categories, draft, drafts, _editAmount (+17 more)

### Community 19 - "Splash Screen"
Cohesion: 0.08
Nodes (18): _complete, _controller, createState, _dataReady, _didFinish, dispose, initState, _logoOpacity (+10 more)

### Community 20 - "Safe Spend Card"
Cohesion: 0.08
Nodes (23): amount, _applyRecommendation, build, color, controller, createState, dispose, evaluation (+15 more)

### Community 21 - "Edit Confirm Card"
Cohesion: 0.08
Nodes (23): EditCommand, ParseSource, accent, build, command, _editAmount, _editKeyword, finance (+15 more)

### Community 22 - "Calendar Screen"
Cohesion: 0.15
Nodes (19): currentUserProvider, supabaseInitializedProvider, build, CalendarScreen, _CalendarScreenState, build, HomeScreen, build (+11 more)

### Community 23 - "Calendar Screen"
Cohesion: 0.09
Nodes (21): amount, _buildMonthGrid, _changeMonth, color, count, createState, _DaySummary, expense (+13 more)

### Community 24 - "Wallet Carousel"
Cohesion: 0.09
Nodes (22): _balanceController, build, _colorHex, createState, deleteRequested, dispose, existing, _iconForType (+14 more)

### Community 25 - "Ikon android"
Cohesion: 0.09
Nodes (22): Android adaptive icon foreground hdpi (teal wallet with rising arrow), Android splash logo hdpi (teal wallet with rising arrow), Android adaptive icon foreground mdpi (teal wallet with rising arrow), Android splash logo mdpi (teal wallet with rising arrow), Android adaptive icon foreground xhdpi (teal wallet with rising arrow), Android splash logo xhdpi (teal wallet with rising arrow), Android adaptive icon foreground xxhdpi (teal wallet with rising arrow), Android splash logo xxhdpi (teal wallet with rising arrow) (+14 more)

### Community 26 - "Modul Main"
Cohesion: 0.09
Nodes (12): createAppRouter, createState, dispose, _handleSplashFinished, initializeDateFormatting, main, _router, showSplash (+4 more)

### Community 27 - "Auth Providers"
Cohesion: 0.09
Nodes (19): _, anonKey, auth, AuthActionResult, AuthController, authSessionProvider, errorMessage, infoMessage (+11 more)

### Community 28 - "Safe Spend Calculator"
Cohesion: 0.10
Nodes (21): _, AffordabilityAssessment, assessPurchase, calculate, dailyAllowance, daysRemainingInMonth, hasEnoughBalance, isSafeMonthly (+13 more)

### Community 29 - "Summary Screen"
Cohesion: 0.11
Nodes (10): amount, _CashflowRow, color, isNet, label, end, main, pumpAndSettle (+2 more)

### Community 30 - "Finance Qa Service"
Cohesion: 0.10
Nodes (17): answer, _answerAffordability, _answerBudgetEvaluation, _answerCategorySpend, _answerSafeSpendToday, _answerTopCategories, _answerTotalIncome, _answerTotalSpend (+9 more)

### Community 31 - "Ai Parser Service"
Cohesion: 0.11
Nodes (11): _anonKey, _apiBaseUrl, _dio, isRemoteConfigured, _localParser, parse, categories, main (+3 more)

### Community 32 - "Transaction Model"
Cohesion: 0.11
Nodes (18): amount, categoryId, copyWith, createdAt, destinationWalletId, fromMap, fromValue, id (+10 more)

### Community 33 - "Auth Screen"
Cohesion: 0.12
Nodes (16): authControllerProvider, AuthScreen, _AuthScreenState, build, _confirmPasswordController, createState, dispose, _emailController (+8 more)

### Community 34 - "Safe Spend Card"
Cohesion: 0.11
Nodes (17): _DayTotalPill, _LegendDot, _MiniMetric, _SmallDot, _AmountField, _BudgetLine, _EvalStat, _EvaluationBanner (+9 more)

### Community 35 - "Modul Wallet"
Cohesion: 0.12
Nodes (16): balance, colorHex, copyWith, createdAt, fromMap, fromValue, iconName, id (+8 more)

### Community 36 - "Budget Evaluator Test"
Cohesion: 0.20
Nodes (3): main, main, main

### Community 37 - "Currency Formatter"
Cohesion: 0.12
Nodes (14): _, CurrencyFormatter, formatCompact, formatCompactNoSymbol, formatDateLabel, formatFullDateWithWeekday, formatMonthYear, formatRupiah (+6 more)

### Community 38 - "Home Screen"
Cohesion: 0.13
Nodes (8): _handleConfirmEdit, _handleConfirmSave, _handleDeleteTransaction, _handleEditTransaction, _openAccountSheet, _openBudgetSheet, _openWalletSheet, chatControllerProvider

### Community 39 - "Finance Providers"
Cohesion: 0.13
Nodes (14): appDatabaseProvider, build, deleteMerchantRule, deleteTransaction, deleteWallet, FinanceController, FinanceState, _loadState (+6 more)

### Community 40 - "Chat Input Bar"
Cohesion: 0.14
Nodes (11): build, ChatInputBar, _ChatInputBarState, _controller, createState, dispose, _focusNode, isParsing (+3 more)

### Community 41 - "Excel Transfer Test"
Cohesion: 0.14
Nodes (5): _initialized, initializeLocalDatabaseFactory, main, service, Tujuan

### Community 42 - "Win32 Window"
Cohesion: 0.16
Nodes (5): Win32Window::Show(), EnableNonClientDpiScaling, WindowClassRegistrar, class_registered_, instance_

### Community 43 - "Modul Utils"
Cohesion: 0.18
Nodes (4): wWinMain(), CreateAndAttachConsole(), GetCommandLineArguments(), Utf8FromUtf16()

### Community 44 - "Win32 Window"
Cohesion: 0.14
Nodes (8): Scale(), Point, x, y, Size, height, width, Win32Window::Win32Window()

### Community 45 - "Seed Data"
Cohesion: 0.15
Nodes (6): _, initialBudgetSettings, initialCategories, initialWallets, SeedData, main

### Community 46 - "Budget Evaluation Card"
Cohesion: 0.15
Nodes (11): BudgetEvaluation, amount, BudgetEvaluationCard, build, color, evaluation, label, onApplyRecommendation (+3 more)

### Community 47 - "Win32 Window"
Cohesion: 0.17
Nodes (6): Win32Window::Destroy(), Win32Window::GetClientArea(), Win32Window, child_content_, quit_on_close_, window_handle_

### Community 48 - "Budget Settings"
Cohesion: 0.17
Nodes (10): BudgetSettings, copyWith, fixedBills, fromMap, id, monthlyBudget, resetDay, savingsTarget (+2 more)

### Community 49 - "Merchant Rule"
Cohesion: 0.17
Nodes (10): categoryId, copyWith, fromMap, id, MerchantRule, pattern, toMap, updatedAt (+2 more)

### Community 50 - "Transaction History Section"
Cohesion: 0.23
Nodes (10): _BudgetSettingsSheet, _BudgetSettingsSheetState, _EditTransactionSheet, _EditTransactionSheetState, TransactionHistorySection, _TransactionHistorySectionState, _ExportActionSheet, _ExportActionSheetState (+2 more)

### Community 51 - "Ikon macos"
Cohesion: 0.17
Nodes (12): macOS app icon app_icon_1024 (Flutter blue logo), macOS app icon app_icon_128 (Flutter blue logo), macOS app icon app_icon_16 (Flutter blue logo), macOS app icon app_icon_256 (Flutter blue logo), macOS app icon app_icon_32 (Flutter blue logo), macOS app icon app_icon_512 (Flutter blue logo), macOS app icon app_icon_64 (Flutter blue logo), Web favicon favicon (Flutter blue logo) (+4 more)

### Community 54 - "Ikon ios"
Cohesion: 0.18
Nodes (11): iOS app icon Icon-App-40x40@1x (FinLog teal wallet and rising arrow), iOS app icon Icon-App-40x40@2x (FinLog teal wallet and rising arrow), iOS app icon Icon-App-40x40@3x (FinLog teal wallet and rising arrow), iOS app icon Icon-App-60x60@2x (FinLog teal wallet and rising arrow), iOS app icon Icon-App-60x60@3x (FinLog teal wallet and rising arrow), iOS app icon Icon-App-76x76@1x (FinLog teal wallet and rising arrow), iOS app icon Icon-App-76x76@2x (FinLog teal wallet and rising arrow), iOS app icon Icon-App-83.5x83.5@2x (FinLog teal wallet and rising arrow) (+3 more)

### Community 55 - "Edit Command Matcher"
Cohesion: 0.18
Nodes (11): TransactionModel, _, after, applyToTransaction, before, EditPreviewItem, _hasMeaningfulChange, _matchesTimeframe (+3 more)

### Community 56 - "Modul Index"
Cohesion: 0.20
Nodes (9): cleanNullableString(), CORS_HEADERS, EditCommandResponse, FinanceQueryResponse, MerchantRuleInput, ParsedTransactionResponse, ParseFinanceRequest, ParseFinanceResponse (+1 more)

### Community 57 - "Win32 Window"
Cohesion: 0.22
Nodes (3): RegisterPlugins(), FlutterWindow::OnCreate(), Win32Window::OnCreate()

### Community 58 - "Flutter Window"
Cohesion: 0.20
Nodes (5): FlutterWindow::OnDestroy(), FlutterWindow, flutter_controller_, project_, Win32Window::OnDestroy()

### Community 60 - "Rupiah Text"
Cohesion: 0.25
Nodes (6): amount, build, color, RupiahText, showPlusSign, size

### Community 61 - "Qa Bubble Card"
Cohesion: 0.25
Nodes (5): QaAnswer, answer, build, onDismiss, QaBubbleCard

### Community 62 - "Finance Providers"
Cohesion: 0.29
Nodes (7): aiParserServiceProvider, ChatController, ChatState, FilterController, financeQaServiceProvider, submitInput, TransactionFilter

### Community 63 - "App Shell"
Cohesion: 0.29
Nodes (3): AppShell, build, navigationShell

### Community 64 - "Analysis Options"
Cohesion: 0.33
Nodes (5): analyzer, exclude, include, linter, rules

### Community 65 - "Modul Manifest"
Cohesion: 0.50
Nodes (3): icons, orientation, prefer_related_applications

## Knowledge Gaps
- **919 isolated node(s):** `Material 3 FinLog Teal`, `Riverpod`, `Supabase Auth`, `SQLite`, `SharedPreferences` (+914 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1116 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **10 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `_` connect `Budget Evaluator` to `Ai Parser Service`, `Budget Evaluator Test`, `Budget Evaluation Card`, `Budget Settings`?**
  _High betweenness centrality (0.070) - this node is a cross-community bridge._
- **Are the 3 inferred relationships involving `FinLog` (e.g. with `Linux bundle` and `FinLog Web`) actually correct?**
  _`FinLog` has 3 INFERRED edges - model-reasoned connections that need verification._
- **What connects `Material 3 FinLog Teal`, `Riverpod`, `Supabase Auth` to the rest of the system?**
  _919 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Finance Providers` be split into smaller, more focused modules?**
  _Cohesion score 0.020833333333333332 - nodes in this community are weakly interconnected._
- **Why does `_` connect `Auth Providers` to `Calendar Screen`, `Modul Main`, `Summary Screen`, `Ai Parser Service`, `Auth Screen`, `Flutter Window`?**
  _High betweenness centrality (0.039) - this node is a cross-community bridge._
- **Should `Excel Finance Service` be split into smaller, more focused modules?**
  _Cohesion score 0.029850746268656716 - nodes in this community are weakly interconnected._
- **Why does `Win32Window` connect `Win32 Window` to `Win32 Window`, `Win32 Window`, `Flutter Window`, `Win32 Window`, `Flutter Window`, `Win32 Window`?**
  _High betweenness centrality (0.029) - this node is a cross-community bridge._

Semantic token usage unavailable from host. Zero denotes unreported usage.
