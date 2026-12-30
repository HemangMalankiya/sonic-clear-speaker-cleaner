import 'package:material_ui/material_ui.dart';

class AppLanguage {
  const AppLanguage({
    required this.code,
    required this.name,
    required this.nativeName,
    required this.regionHint,
    this.isRtl = false,
  });

  final String code;
  final String name;
  final String nativeName;
  final String regionHint;
  final bool isRtl;

  Locale get locale => Locale(code);

  static const List<AppLanguage> supported = [
    AppLanguage(
      code: 'en',
      name: 'English',
      nativeName: 'English',
      regionHint: 'US / Global',
    ),
    AppLanguage(
      code: 'hi',
      name: 'Hindi',
      nativeName: 'हिन्दी',
      regionHint: 'India',
    ),
    AppLanguage(
      code: 'gu',
      name: 'Gujarati',
      nativeName: 'ગુજરાતી',
      regionHint: 'India',
    ),
    AppLanguage(
      code: 'es',
      name: 'Spanish',
      nativeName: 'Español',
      regionHint: 'España / LatAm',
    ),
    AppLanguage(
      code: 'pt',
      name: 'Portuguese',
      nativeName: 'Português',
      regionHint: 'Brasil / Portugal',
    ),
    AppLanguage(
      code: 'ar',
      name: 'Arabic',
      nativeName: 'العربية',
      regionHint: 'MENA',
      isRtl: true,
    ),
    AppLanguage(
      code: 'id',
      name: 'Indonesian',
      nativeName: 'Bahasa Indonesia',
      regionHint: 'Indonesia',
    ),
    AppLanguage(
      code: 'fr',
      name: 'French',
      nativeName: 'Français',
      regionHint: 'France / Global',
    ),
    AppLanguage(
      code: 'de',
      name: 'German',
      nativeName: 'Deutsch',
      regionHint: 'DACH',
    ),
  ];

  static AppLanguage byCode(String code) {
    return supported.firstWhere(
      (lang) => lang.code == code,
      orElse: () => supported.first,
    );
  }
}
