/// Filters chat messages to prevent sharing personal contact info
/// and trading outside the app.
class ChatFilter {
  ChatFilter._();

  /// Returns a rejection reason key if the message violates policy,
  /// or `null` if it's clean.
  static String? check(String text) {
    final normalized = _normalize(text);

    if (_containsPhoneNumber(normalized)) return 'filter_phone';
    if (_containsExternalApp(normalized)) return 'filter_external_app';
    if (_containsAddress(normalized)) return 'filter_address';
    if (_containsEmail(normalized)) return 'filter_email';
    if (_containsLink(normalized)) return 'filter_link';

    return null;
  }

  // ── Phone numbers ──────────────────────────────────────────────

  static bool _containsPhoneNumber(String text) {
    final stripped = text.replaceAll(RegExp(r'[\s\-\.\(\)\+]'), '');

    if (RegExp(r'\d{7,}').hasMatch(stripped)) return true;

    final arabicStripped =
        text.replaceAll(RegExp(r'[\s\-\.\(\)\+]'), '');
    if (RegExp(r'[\u0660-\u0669]{7,}').hasMatch(arabicStripped)) return true;

    if (RegExp(
            r'\b(my\s*number|phone\s*number|call\s*me|give\s*me\s*your\s*number|send\s*me\s*your\s*number|my\s*phone|contact\s*me)\b',
            caseSensitive: false)
        .hasMatch(text)) return true;

    if (RegExp(
            r'(رقم(ي|ك)?|تلفون(ي|ك)?|هاتف(ي|ك)?|موبايل(ي|ك)?|اتصل\s*بي|گروبي|خابرني|ارسل(ي|لي)?\s*رقم|اعطيني\s*رقم|شنو\s*رقم)')
        .hasMatch(text)) return true;

    return false;
  }

  // ── External apps / social media ───────────────────────────────

  static bool _containsExternalApp(String text) {
    if (RegExp(
            r'\b(whatsapp|whats\s*app|telegram|viber|signal|imo|snapchat|snap\s*chat|instagram|insta|facebook|fb|messenger|tiktok|twitter|wechat)\b',
            caseSensitive: false)
        .hasMatch(text)) return true;

    if (RegExp(
            r'(واتساب|واتس\s*اب|تلغرام|تليغرام|تليگرام|فايبر|سيگنال|سنابجات|سناب\s*شات|انستغرام|انستقرام|فيسبوك|فيس\s*بوك|ماسنجر|تيك\s*توك|ايمو)')
        .hasMatch(text)) return true;

    return false;
  }

  // ── Addresses ──────────────────────────────────────────────────

  static bool _containsAddress(String text) {
    if (RegExp(
            r'\b(my\s*address|home\s*address|street\s*name|house\s*number|come\s*to\s*my|meet\s*me\s*at|location\s*is|i\s*live\s*in|i\s*live\s*at)\b',
            caseSensitive: false)
        .hasMatch(text)) return true;

    if (RegExp(
            r'(عنوان(ي|ك)?|موقع(ي|ك)?|محل(تي|تك)?|شارع|زقاق|دار(ي|ك)?|تعال\s*(عد|عند)|اجي?\s*(عد|عند)|مكان(ي|ك)?|اسكن\s*ب)')
        .hasMatch(text)) return true;

    return false;
  }

  // ── Email ──────────────────────────────────────────────────────

  static bool _containsEmail(String text) {
    if (RegExp(r'[\w.+-]+@[\w-]+\.[\w.]+').hasMatch(text)) return true;

    if (RegExp(r'\b(my\s*email|send\s*email|email\s*me|gmail|yahoo|hotmail|outlook)\b',
            caseSensitive: false)
        .hasMatch(text)) return true;

    if (RegExp(r'(ايميل(ي|ك)?|بريد(ي|ك)?\s*(الالكتروني)?|جيميل|ياهو|هوتميل)')
        .hasMatch(text)) return true;

    return false;
  }

  // ── Links / URLs ───────────────────────────────────────────────

  static bool _containsLink(String text) {
    if (RegExp(r'https?://', caseSensitive: false).hasMatch(text)) return true;
    if (RegExp(r'www\.', caseSensitive: false).hasMatch(text)) return true;
    if (RegExp(r'\b(bit\.ly|t\.me|wa\.me|goo\.gl)\b', caseSensitive: false)
        .hasMatch(text)) return true;
    return false;
  }

  // ── Helpers ────────────────────────────────────────────────────

  static String _normalize(String text) {
    return text
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .trim();
  }

  // ── Human-readable filter messages (car_shop is English-only) ──

  static const Map<String, String> messages = {
    'filter_phone':
        'Sharing phone numbers is not allowed. Please keep all communication within the app.',
    'filter_external_app':
        'Sharing external app contacts (WhatsApp, Telegram, etc.) is not allowed.',
    'filter_address':
        'Sharing personal addresses is not allowed for your safety.',
    'filter_email':
        'Sharing email addresses is not allowed. Please keep all communication within the app.',
    'filter_link': 'Sharing links is not allowed.',
  };
}
