import 'package:car_shop/core/localization/app_localizations.dart';

/// Sentinel value used in the customer app brand dropdown to let the user type
/// a brand manually. Kept here for display consistency.
const String kOtherBrandValue = '__other__';

/// Returns a localized display string for a brand value.
///
/// If [brand] is a known localization key, it is translated. Otherwise it is
/// returned as-is (for custom "Other" brand entries).
String localizedBrand(String? brand, String lang) {
  if (brand == null || brand.isEmpty) return '';
  if (brand == kOtherBrandValue) return '';
  final translated = AppLocalizations.t(brand, lang);
  // If the key is missing, fallback to the raw value (e.g. custom text).
  return translated == brand ? brand : translated;
}
