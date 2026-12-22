// Supabase Edge Function (Deno / TypeScript)
// Endpoint: POST /functions/v1/parse-finance
// Env vars required: GEMINI_API_KEY (optional: GEMINI_MODEL)

interface MerchantRuleInput {
  pattern: string;
  category?: string | null;
  wallet?: string | null;
}

interface ParseFinanceRequest {
  input: string;
  currentDate?: string;
  wallets?: string[];
  walletTypes?: Record<string, string>;
  categories?: {
    expense?: string[];
    income?: string[];
  };
  merchantRules?: MerchantRuleInput[];
}

interface ParsedTransactionResponse {
  type: "expense" | "income" | "transfer";
  amount: number;
  category: string | null;
  wallet: string;
  destinationWallet: string | null;
  merchant: string | null;
  note: string;
  date: string;
  confidence: number;
  isInternalTransfer: boolean;
}

interface FinanceQueryResponse {
  queryType:
    | "category_spend"
    | "total_spend"
    | "total_income"
    | "wallet_balance"
    | "affordability_check"
    | "top_categories"
    | "safe_spend_today"
    | "budget_evaluation";
  category: string | null;
  wallet: string | null;
  amountToCheck: number | null;
  itemName: string | null;
  timeframe:
    | "today"
    | "yesterday"
    | "this_week"
    | "this_month"
    | "last_month"
    | "all_time";
}

interface EditCommandResponse {
  action: "update" | "delete";
  filterWallet: string | null;
  filterCategory: string | null;
  filterType: "expense" | "income" | "transfer" | null;
  filterKeyword: string | null;
  filterTimeframe:
    | "today"
    | "yesterday"
    | "this_week"
    | "this_month"
    | "last_month"
    | "all_time"
    | null;
  filterMonth: number | null;
  filterYear: number | null;
  onlyLatest: boolean;
  newWallet: string | null;
  newDestinationWallet: string | null;
  newCategory: string | null;
  newType: "expense" | "income" | "transfer" | null;
  newAmount: number | null;
  newNote: string | null;
  summary: string | null;
}

interface ParseFinanceResponse {
  intent: "add_transactions" | "query_finance" | "edit_transactions" | "unknown";
  transactions: ParsedTransactionResponse[];
  query: FinanceQueryResponse | null;
  editCommand: EditCommandResponse | null;
  warning: string | null;
}

const CORS_HEADERS: Record<string, string> = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const SYSTEM_PROMPT = `Kamu adalah engine AI parser & asisten keuangan pribadi Indonesia untuk aplikasi FinLog.
Tugasmu mengubah kalimat santai Bahasa Indonesia (termasuk typo, singkatan seperti rb/k/jt, multi-transaksi, pertanyaan keuangan, maupun perintah edit/koreksi transaksi massal) menjadi JSON valid.

ATURAN KETAT:
1. Keluarkan HANYA objek JSON valid tanpa markdown fence atau penjelasan tambahan.
2. Tentukan "intent":
   - "add_transactions": jika user mencatat pengeluaran, pemasukan, atau transfer baru.
   - "query_finance": jika user bertanya soal pengeluaran, saldo, kategori terbesar, evaluasi keuangan, atau apakah aman membeli sesuatu.
   - "edit_transactions": jika user meminta mengubah, memindahkan, mengoreksi, mengonversi, atau menghapus transaksi yang SUDAH tercatat (mis. "ubah transaksi yang dari cash ke Bank", "ganti kategori indomaret jadi belanja", "ubah semua isi seabank jadi transfer ke seabank", "hapus transaksi terakhir").
   - "unknown": jika tidak jelas atau tidak ada nominal/pertanyaan/perintah edit keuangan.
3. Aturan Transaksi Baru ("add_transactions"):
   - "type": "expense" | "income" | "transfer".
   - Transfer antar-dompet milik sendiri (mis. "topup gopay 100rb dari bca", "tarik tunai bca 500rb" -> BCA ke Cash) WAJIB memakai type = "transfer", isInternalTransfer = true, category = null, wallet = sumber, destinationWallet = tujuan.
   - Transfer ke orang lain (mis. "trasnfer ayah 1 juta", "tf ibu 500rb") adalah pengeluaran: type = "expense", isInternalTransfer = false, category = "Keluarga".
   - Nominal selalu integer Rupiah (contoh: "15 ribu" -> 15000, "1,5jt" -> 1500000, "25k" -> 25000).
   - Prioritaskan daftar merchantRules user jika merchant cocok.
   - Pilih category dan wallet HANYA dari daftar yang diberikan di konteks user. Jika dompet tidak disebut, gunakan dompet pertama pada daftar.
   - Konversi tanggal relatif ("kemarin", "2 hari lalu") berdasarkan currentDate ke format ISO-8601.
4. Aturan Perintah Edit ("edit_transactions"):
   - Gunakan "editCommand" dengan field filter (apa yang mau dicari) dan field perubahan (newWallet, newDestinationWallet, newCategory, newType, newAmount, newNote) atau action = "delete".
   - Jika user menyebut dompet generik seperti "Bank" atau "rekening", petakan ke nama dompet bertipe "bank" di daftar walletTypes/wallets (misalnya "BCA"). Jika user menyebut "tunai", petakan ke dompet bertipe "cash" (misalnya "Cash").
   - Jika user tidak menyebut waktu (mis. "ubah transaksi yang dari cash ke Bank"), biarkan filterTimeframe = null dan filterMonth = null agar berlaku untuk semua transaksi yang cocok.
   - Contoh 1: "ubah transaksi yang dari cash ke Bank" -> editCommand: { action: "update", filterWallet: "Cash", newWallet: "BCA", summary: "Ubah dompet Cash -> BCA" }.
   - Contoh 2: "ganti kategori semua transaksi indomaret jadi belanja" -> editCommand: { action: "update", filterKeyword: "indomaret", newCategory: "Belanja", summary: "Ubah kategori indomaret -> Belanja" }.
   - Contoh 3: "ubah semua isi seabank jadi transfer ke seabank" -> editCommand: { action: "update", filterKeyword: "isi seabank", newType: "transfer", newDestinationWallet: "SeaBank", summary: "Ubah isi seabank -> Transfer ke SeaBank" }.
   - Jangan salah kira pengeluaran seperti "ganti oli motor 75rb" sebagai edit_transactions; itu adalah add_transactions (expense).
5. Skema Output JSON:
{
  "intent": "add_transactions" | "query_finance" | "edit_transactions" | "unknown",
  "transactions": [
    {
      "type": "expense" | "income" | "transfer",
      "amount": 15000,
      "category": "Jajan" | null,
      "wallet": "Cash",
      "destinationWallet": null | "GoPay",
      "merchant": "indomaret" | null,
      "note": "Jajan indomaret",
      "date": "2026-12-13T10:00:00.000Z",
      "confidence": 0.95,
      "isInternalTransfer": false
    }
  ],
  "query": null | {
    "queryType": "category_spend" | "total_spend" | "total_income" | "wallet_balance" | "affordability_check" | "top_categories" | "safe_spend_today" | "budget_evaluation",
    "category": "Jajan" | null,
    "wallet": "GoPay" | null,
    "amountToCheck": 300000 | null,
    "itemName": "sepatu" | null,
    "timeframe": "today" | "yesterday" | "this_week" | "this_month" | "last_month" | "all_time"
  },
  "editCommand": null | {
    "action": "update" | "delete",
    "filterWallet": "Cash" | null,
    "filterCategory": null | "Jajan",
    "filterType": null | "expense" | "income" | "transfer",
    "filterKeyword": null | "indomaret",
    "filterTimeframe": null | "today" | "yesterday" | "this_week" | "this_month" | "last_month" | "all_time",
    "filterMonth": null | 11,
    "filterYear": null | 2026,
    "onlyLatest": false,
    "newWallet": "BCA" | null,
    "newDestinationWallet": null | "SeaBank",
    "newCategory": null | "Belanja",
    "newType": null | "expense" | "income" | "transfer",
    "newAmount": null | 25000,
    "newNote": null | "Catatan baru",
    "summary": "Ubah dompet Cash -> BCA"
  },
  "warning": null | "Pesan singkat jika ada ambiguitas"
}`;

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...CORS_HEADERS,
      "Content-Type": "application/json; charset=utf-8",
    },
  });
}

function cleanNullableString(value: unknown): string | null {
  if (typeof value !== "string") return null;
  const trimmed = value.trim();
  return trimmed.length > 0 ? trimmed : null;
}

function sanitizeResponse(
  raw: Record<string, unknown>,
  fallbackDate: string,
  defaultWallet: string,
): ParseFinanceResponse {
  const validIntents = new Set([
    "add_transactions",
    "query_finance",
    "edit_transactions",
    "unknown",
  ]);
  const intent =
    typeof raw.intent === "string" && validIntents.has(raw.intent)
      ? (raw.intent as ParseFinanceResponse["intent"])
      : "unknown";

  const transactions: ParsedTransactionResponse[] = [];
  if (Array.isArray(raw.transactions)) {
    for (const item of raw.transactions) {
      if (!item || typeof item !== "object") continue;
      const obj = item as Record<string, unknown>;
      const amount = Math.round(Number(obj.amount ?? 0));
      if (!Number.isFinite(amount) || amount <= 0) continue;

      const rawType = String(obj.type ?? "expense");
      const type: ParsedTransactionResponse["type"] =
        rawType === "income" || rawType === "transfer" ? rawType : "expense";

      const wallet =
        typeof obj.wallet === "string" && obj.wallet.trim().length > 0
          ? obj.wallet.trim()
          : defaultWallet;

      const destinationWallet =
        typeof obj.destinationWallet === "string" &&
        obj.destinationWallet.trim().length > 0
          ? obj.destinationWallet.trim()
          : null;

      transactions.push({
        type,
        amount,
        category:
          type === "transfer"
            ? null
            : typeof obj.category === "string" && obj.category.trim().length > 0
            ? obj.category.trim()
            : "Lainnya",
        wallet,
        destinationWallet,
        merchant:
          typeof obj.merchant === "string" && obj.merchant.trim().length > 0
            ? obj.merchant.trim().toLowerCase()
            : null,
        note: typeof obj.note === "string" ? obj.note.trim() : "",
        date:
          typeof obj.date === "string" && !Number.isNaN(Date.parse(obj.date))
            ? obj.date
            : fallbackDate,
        confidence: Math.min(1, Math.max(0, Number(obj.confidence ?? 0.9))),
        isInternalTransfer: Boolean(
          obj.isInternalTransfer ?? type === "transfer",
        ),
      });
    }
  }

  const validTimeframes = new Set([
    "today",
    "yesterday",
    "this_week",
    "this_month",
    "last_month",
    "all_time",
  ]);
  const validTxTypes = new Set(["expense", "income", "transfer"]);

  let query: FinanceQueryResponse | null = null;
  if (raw.query && typeof raw.query === "object") {
    const q = raw.query as Record<string, unknown>;
    const validQueryTypes = new Set([
      "category_spend",
      "total_spend",
      "total_income",
      "wallet_balance",
      "affordability_check",
      "top_categories",
      "safe_spend_today",
      "budget_evaluation",
    ]);
    const queryType =
      typeof q.queryType === "string" && validQueryTypes.has(q.queryType)
        ? (q.queryType as FinanceQueryResponse["queryType"])
        : "total_spend";
    const timeframe =
      typeof q.timeframe === "string" && validTimeframes.has(q.timeframe)
        ? (q.timeframe as FinanceQueryResponse["timeframe"])
        : "this_month";

    const amountVal = Number(q.amountToCheck);
    query = {
      queryType,
      category: cleanNullableString(q.category),
      wallet: cleanNullableString(q.wallet),
      amountToCheck:
        Number.isFinite(amountVal) && amountVal > 0
          ? Math.round(amountVal)
          : null,
      itemName: cleanNullableString(q.itemName),
      timeframe,
    };
  }

  let editCommand: EditCommandResponse | null = null;
  if (raw.editCommand && typeof raw.editCommand === "object") {
    const e = raw.editCommand as Record<string, unknown>;
    const action: EditCommandResponse["action"] =
      e.action === "delete" ? "delete" : "update";
    const filterType =
      typeof e.filterType === "string" && validTxTypes.has(e.filterType)
        ? (e.filterType as EditCommandResponse["filterType"])
        : null;
    const newType =
      typeof e.newType === "string" && validTxTypes.has(e.newType)
        ? (e.newType as EditCommandResponse["newType"])
        : null;
    const filterTimeframe =
      typeof e.filterTimeframe === "string" &&
      validTimeframes.has(e.filterTimeframe)
        ? (e.filterTimeframe as EditCommandResponse["filterTimeframe"])
        : null;
    const monthVal = Math.round(Number(e.filterMonth));
    const yearVal = Math.round(Number(e.filterYear));
    const newAmountVal = Math.round(Number(e.newAmount));

    editCommand = {
      action,
      filterWallet: cleanNullableString(e.filterWallet),
      filterCategory: cleanNullableString(e.filterCategory),
      filterType,
      filterKeyword: cleanNullableString(e.filterKeyword),
      filterTimeframe,
      filterMonth:
        Number.isFinite(monthVal) && monthVal >= 1 && monthVal <= 12
          ? monthVal
          : null,
      filterYear:
        Number.isFinite(yearVal) && yearVal >= 2000 && yearVal <= 2100
          ? yearVal
          : null,
      onlyLatest: Boolean(e.onlyLatest),
      newWallet: cleanNullableString(e.newWallet),
      newDestinationWallet: cleanNullableString(e.newDestinationWallet),
      newCategory: cleanNullableString(e.newCategory),
      newType,
      newAmount:
        Number.isFinite(newAmountVal) && newAmountVal > 0 ? newAmountVal : null,
      newNote: cleanNullableString(e.newNote),
      summary: cleanNullableString(e.summary),
    };
  }

  return {
    intent,
    transactions,
    query,
    editCommand,
    warning: typeof raw.warning === "string" ? raw.warning : null,
  };
}

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: CORS_HEADERS });
  }

  if (req.method !== "POST") {
    return jsonResponse({ error: "Method not allowed. Use POST." }, 405);
  }

  const apiKey = Deno.env.get("GEMINI_API_KEY");
  if (!apiKey) {
    return jsonResponse(
      { error: "GEMINI_API_KEY is not configured on the server." },
      500,
    );
  }

  let payload: ParseFinanceRequest;
  try {
    payload = (await req.json()) as ParseFinanceRequest;
  } catch {
    return jsonResponse({ error: "Invalid JSON body." }, 400);
  }

  const userInput = typeof payload.input === "string" ? payload.input.trim() : "";
  if (!userInput) {
    return jsonResponse({ error: "Field 'input' is required." }, 400);
  }

  const currentDate = payload.currentDate ?? new Date().toISOString();
  const wallets = Array.isArray(payload.wallets) && payload.wallets.length > 0
    ? payload.wallets
    : ["Cash", "Bank", "E-Wallet"];
  const expenseCategories = payload.categories?.expense ?? [
    "Makan & Minum",
    "Jajan",
    "Transportasi",
    "Belanja",
    "Tagihan",
    "Keluarga",
    "Lainnya",
  ];
  const incomeCategories = payload.categories?.income ?? [
    "Gaji",
    "Bonus",
    "Lainnya",
  ];
  const merchantRules = Array.isArray(payload.merchantRules)
    ? payload.merchantRules
    : [];

  const model = Deno.env.get("GEMINI_MODEL") ?? "gemini-3.5-flash-lite";
  const geminiUrl =
    `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent?key=${encodeURIComponent(apiKey)}`;

  const userContext = JSON.stringify({
    input: userInput,
    currentDate,
    wallets,
    walletTypes: payload.walletTypes ?? {},
    categories: {
      expense: expenseCategories,
      income: incomeCategories,
    },
    merchantRules,
  });

  try {
    const geminiRes = await fetch(geminiUrl, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        systemInstruction: {
          parts: [{ text: SYSTEM_PROMPT }],
        },
        contents: [
          {
            role: "user",
            parts: [{ text: userContext }],
          },
        ],
        generationConfig: {
          temperature: 0.1,
          responseMimeType: "application/json",
        },
      }),
    });

    if (!geminiRes.ok) {
      const errText = await geminiRes.text();
      return jsonResponse(
        { error: "Upstream Gemini API error", details: errText.slice(0, 300) },
        502,
      );
    }

    const geminiJson = await geminiRes.json();
    const rawText: string | undefined =
      geminiJson?.candidates?.[0]?.content?.parts?.[0]?.text;

    if (!rawText) {
      return jsonResponse({ error: "Empty response from Gemini model." }, 502);
    }

    const cleaned = rawText
      .replace(/^```json\s*/i, "")
      .replace(/```$/i, "")
      .trim();
    const parsedJson = JSON.parse(cleaned) as Record<string, unknown>;
    const sanitized = sanitizeResponse(parsedJson, currentDate, wallets[0]);

    return jsonResponse(sanitized, 200);
  } catch (error) {
    const message = error instanceof Error ? error.message : String(error);
    return jsonResponse(
      { error: "Failed to parse finance input", details: message },
      500,
    );
  }
});
