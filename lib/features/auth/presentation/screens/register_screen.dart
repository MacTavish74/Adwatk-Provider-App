import 'package:car_shop/core/localization/app_localizations.dart';
import 'package:car_shop/core/localization/locale_provider.dart';
import 'package:car_shop/core/theme/app_theme.dart';
import 'package:car_shop/core/utils/validators.dart';
import 'package:car_shop/features/auth/presentation/notifiers/auth_notifier.dart';
import 'package:car_shop/features/auth/presentation/providers/auth_providers.dart';
import 'package:car_shop/features/auth/presentation/widgets/auth_text_field.dart';
import 'package:car_shop/features/auth/presentation/widgets/places_autocomplete_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl_phone_field/country_picker_dialog.dart';
import 'package:intl_phone_field/intl_phone_field.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _shopNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  String _fullPhoneNumber = '';
  double? _selectedLat;
  double? _selectedLng;

  static const _specializationOptions = [
    'Japanese',
    'German',
    'American',
    'Korean',
    'French',
    'Chinese',
  ];

  String _localizedSpecialization(String option, String lang) {
    switch (option) {
      case 'Japanese':
        return AppLocalizations.t('japanese', lang);
      case 'German':
        return AppLocalizations.t('german', lang);
      case 'American':
        return AppLocalizations.t('american', lang);
      case 'Korean':
        return AppLocalizations.t('korean', lang);
      case 'French':
        return AppLocalizations.t('french', lang);
      case 'Chinese':
        return AppLocalizations.t('chinese', lang);
      default:
        return option;
    }
  }
  final Set<String> _selectedSpecializations = {};

  @override
  void dispose() {
    _shopNameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _onRegister() async {
    final lang = ref.read(localeProvider).languageCode;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedSpecializations.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.t('specializations_required', lang)),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final success = await ref.read(authNotifierProvider.notifier).register(
          address: _addressController.text,
          shopName: _shopNameController.text,
          phoneNumber: _fullPhoneNumber,
          email: _emailController.text,
          password: _passwordController.text,
          specializations: _selectedSpecializations.toList(),
          shopLat: _selectedLat,
          shopLng: _selectedLng,
        );
    if (!success && mounted) {
      final error = ref.read(authNotifierProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error ?? 'Registration failed'),
          backgroundColor: AppTheme.errorColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
      ref.read(authNotifierProvider.notifier).clearError();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final lang = ref.watch(localeProvider).languageCode;
    final theme = Theme.of(context);
    final isLoading = authState.status == AuthStatus.loading;

    return Scaffold(
      appBar: AppBar(
        title: const Text('ادواتك'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.language),
            onPressed: () => ref.read(localeProvider.notifier).toggle(),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(context, lang),
                const SizedBox(height: 24),
                AuthTextField(
                  controller: _shopNameController,
                  label: AppLocalizations.t('shop_name', lang),
                  hint: AppLocalizations.t('shop_name_hint', lang),
                  prefixIcon: Icons.store_outlined,
                  validator: (value) => Validators.shopName(value, lang),
                ),
                const SizedBox(height: 16),
                AuthTextField(
                  controller: _addressController,
                  label: AppLocalizations.t('address', lang),
                  hint: AppLocalizations.t('address_hint', lang),
                  prefixIcon: Icons.location_on_outlined,
                  validator: (value) => Validators.name(value, lang),
                ),
                const SizedBox(height: 16),
                PlacesAutocompleteField(
                  label: AppLocalizations.t('location', lang),
                  hint: AppLocalizations.t('location_hint', lang),
                  onPlaceSelected: (lat, lng, address) {
                    setState(() {
                      _selectedLat = lat;
                      _selectedLng = lng;
                    });
                  },
                ),
                const SizedBox(height: 16),
                IntlPhoneField(
                  controller: _phoneController,
                  decoration: InputDecoration(
                    labelText: AppLocalizations.t('phone_number', lang),
                    hintText: AppLocalizations.t('phone_number_hint', lang),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: theme.colorScheme.primary,
                        width: 2,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                  ),
                  flagsButtonPadding: const EdgeInsets.only(left: 12),
                  showDropdownIcon: true,
                  dropdownIconPosition: IconPosition.trailing,
                  dropdownDecoration: BoxDecoration(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  pickerDialogStyle: PickerDialogStyle(
                    backgroundColor: Colors.white,
                  ),
                  initialCountryCode: 'IQ',
                  onChanged: (phone) {
                    _fullPhoneNumber = phone.completeNumber;
                  },
                  validator: (phone) {
                    if (phone == null || phone.number.isEmpty) {
                      return AppLocalizations.t('enter_phone', lang);
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                AuthTextField(
                  controller: _emailController,
                  label: AppLocalizations.t('email', lang),
                  hint: AppLocalizations.t('email_hint', lang),
                  keyboardType: TextInputType.emailAddress,
                  prefixIcon: Icons.email_outlined,
                  validator: (value) => Validators.email(value, lang),
                ),
                const SizedBox(height: 16),
                AuthTextField(
                  controller: _passwordController,
                  label: AppLocalizations.t('password', lang),
                  hint: AppLocalizations.t('password_hint', lang),
                  isPassword: true,
                  prefixIcon: Icons.lock_outline,
                  validator: (value) => Validators.password(value, lang),
                ),
                const SizedBox(height: 16),
                AuthTextField(
                  controller: _confirmPasswordController,
                  label: AppLocalizations.t('confirm_password', lang),
                  hint: AppLocalizations.t('confirm_password_hint', lang),
                  isPassword: true,
                  prefixIcon: Icons.lock_outline,
                  validator: (value) => Validators.confirmPassword(
                    value,
                    _passwordController.text,
                    lang,
                  ),
                ),
                const SizedBox(height: 20),
                _buildSpecializations(lang),
                const SizedBox(height: 12),
                _buildRoleNote(lang),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: isLoading ? null : _onRegister,
                  child: isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(AppLocalizations.t('create_account', lang)),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      AppLocalizations.t('has_account', lang),
                      style: TextStyle(color: Colors.grey),
                    ),
                    TextButton(
                      onPressed: isLoading ? null : () => context.go('/login'),
                      child: Text(AppLocalizations.t('sign_in_link', lang)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, String lang) {
    return Column(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: AppTheme.primaryColor,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Icon(
            Icons.car_repair,
            color: Colors.white,
            size: 44,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          AppLocalizations.t('create_account', lang),
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryColor,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          AppLocalizations.t('register_subtitle', lang),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey[600],
              ),
        ),
      ],
    );
  }

  Widget _buildSpecializations(String lang) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocalizations.t('specializations', lang),
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.grey[800],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          AppLocalizations.t('specializations_subtitle', lang),
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: _specializationOptions.map((option) {
            final selected = _selectedSpecializations.contains(option);
            return FilterChip(
              label: Text(_localizedSpecialization(option, lang)),
              selected: selected,
              onSelected: (value) {
                setState(() {
                  if (value) {
                    _selectedSpecializations.add(option);
                  } else {
                    _selectedSpecializations.remove(option);
                  }
                });
              },
              selectedColor: AppTheme.primaryColor.withValues(alpha: 0.15),
              checkmarkColor: AppTheme.primaryColor,
              labelStyle: TextStyle(
                color: selected ? AppTheme.primaryColor : Colors.grey[700],
                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(
                  color: selected
                      ? AppTheme.primaryColor
                      : Colors.grey.shade300,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildRoleNote(String lang) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppTheme.primaryColor.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, size: 18, color: AppTheme.primaryColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              AppLocalizations.t('shop_role_note', lang),
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[700],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
