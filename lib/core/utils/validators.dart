import 'package:car_shop/core/localization/app_localizations.dart';

class Validators {
  static String? email(String? value, String lang) {
    if (value == null || value.trim().isEmpty) {
      return AppLocalizations.t('email_required', lang);
    }
    final emailRegex = RegExp(r'^[\w-.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value.trim())) {
      return AppLocalizations.t('valid_email', lang);
    }
    return null;
  }

  static String? password(String? value, String lang) {
    if (value == null || value.isEmpty) {
      return AppLocalizations.t('password_required', lang);
    }
    if (value.length < 6) {
      return AppLocalizations.t('password_min', lang);
    }
    return null;
  }

  static String? name(String? value, String lang) {
    if (value == null || value.trim().isEmpty) {
      return AppLocalizations.t('field_required', lang);
    }
    return null;
  }

  static String? phoneNumber(String? value, String lang) {
    if (value == null || value.trim().isEmpty) {
      return AppLocalizations.t('phone_required', lang);
    }
    final phoneRegex = RegExp(r'^\+?[0-9]{7,15}$');
    if (!phoneRegex.hasMatch(value.trim().replaceAll(' ', ''))) {
      return AppLocalizations.t('valid_phone', lang);
    }
    return null;
  }

  static String? shopName(String? value, String lang) {
    if (value == null || value.trim().isEmpty) {
      return AppLocalizations.t('shop_name_required', lang);
    }
    if (value.trim().length < 2) {
      return AppLocalizations.t('shop_name_min', lang);
    }
    return null;
  }

  static String? confirmPassword(String? value, String password, String lang) {
    if (value == null || value.isEmpty) {
      return AppLocalizations.t('confirm_password_required', lang);
    }
    if (value != password) {
      return AppLocalizations.t('passwords_no_match', lang);
    }
    return null;
  }
}
