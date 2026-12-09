abstract final class ProjectValidation {
  static final RegExp _startsWithLetter = RegExp(r'^[A-Za-zÀ-ÖØ-öø-ÿŒœŸ]');
  static final RegExp _containsLetter = RegExp(r'[A-Za-zÀ-ÖØ-öø-ÿŒœŸ]');
  static final RegExp _emailPattern = RegExp(
    r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$',
  );
  static final RegExp _phoneAllowed = RegExp(r'^[+\d\s.\-()]{6,25}$');
  static final RegExp _yearRangePattern = RegExp(
    r'^(\d{4})(?:\s*[–\-]\s*(\d{4}))?$',
  );

  static String? title(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Le titre est obligatoire.';
    }
    if (trimmed.length < 3) {
      return 'Le titre doit contenir au moins 3 caractères.';
    }
    if (trimmed.length > 80) {
      return 'Le titre ne peut pas dépasser 80 caractères.';
    }
    if (!_startsWithLetter.hasMatch(trimmed)) {
      return 'Le titre doit commencer par une lettre (pas de chiffre ni symbole).';
    }
    return null;
  }

  static String? personName(String? value, {String label = 'Le nom'}) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return '$label est obligatoire.';
    }
    if (trimmed.length < 2) {
      return '$label doit contenir au moins 2 caractères.';
    }
    if (trimmed.length > 80) {
      return '$label ne peut pas dépasser 80 caractères.';
    }
    if (!_startsWithLetter.hasMatch(trimmed)) {
      return '$label doit commencer par une lettre.';
    }
    return null;
  }

  static String? optionalTextWithLetters(
    String? value, {
    required String label,
    int maxLength = 120,
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    if (trimmed.length > maxLength) {
      return '$label ne peut pas dépasser $maxLength caractères.';
    }
    if (!_containsLetter.hasMatch(trimmed)) {
      return '$label doit contenir au moins une lettre.';
    }
    return null;
  }

  static String? shortDescription(String? value) {
    final length = value?.trim().length ?? 0;
    if (length < 20) {
      return 'La description courte doit contenir au moins 20 caractères.';
    }
    if (length > 250) {
      return 'La description courte ne peut pas dépasser 250 caractères.';
    }
    return null;
  }

  static String? detailedDescription(String? value) {
    final length = value?.trim().length ?? 0;
    if (length < 40) {
      return 'La description détaillée doit contenir au moins 40 caractères.';
    }
    if (length > 2000) {
      return 'La description détaillée ne peut pas dépasser 2 000 caractères.';
    }
    return null;
  }

  static String? teamSize({required bool isTeam, required String value}) {
    final size = int.tryParse(value.trim());
    if (size == null || size < (isTeam ? 2 : 1) || size > (isTeam ? 20 : 1)) {
      return isTeam
          ? 'Une équipe comprend de 2 à 20 personnes.'
          : 'Un projet individuel compte une personne.';
    }
    return null;
  }

  static String? email(String? value, {bool requiredField = false}) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return requiredField ? 'L’adresse e-mail est obligatoire.' : null;
    }
    if (!_emailPattern.hasMatch(trimmed)) {
      return 'Entrez une adresse e-mail valide (ex. nom@domaine.com).';
    }
    return null;
  }

  static String? phone(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final digitsCount = RegExp(r'\d').allMatches(trimmed).length;
    if (!_phoneAllowed.hasMatch(trimmed) ||
        digitsCount < 8 ||
        digitsCount > 15) {
      return 'Entrez un numéro de téléphone valide (8 à 15 chiffres).';
    }
    return null;
  }

  static String? academicYear(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final match = _yearRangePattern.firstMatch(trimmed);
    if (match == null) {
      return 'Format attendu : AAAA ou AAAA–AAAA (ex. 2024–2027).';
    }
    final startYear = int.parse(match.group(1)!);
    final endYearText = match.group(2);
    if (startYear < 1990 || startYear > 2040) {
      return 'L’année universitaire doit être comprise entre 1990 et 2040.';
    }
    if (endYearText != null) {
      final endYear = int.parse(endYearText);
      if (endYear < startYear || endYear > 2045) {
        return 'L’année de fin doit suivre l’année de début.';
      }
    }
    return null;
  }

  static String? url(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    if (RegExp(r'\s').hasMatch(text)) {
      return 'Le lien ne doit pas contenir d’espaces.';
    }
    final uri = Uri.tryParse(text);
    final validHost =
        uri != null &&
        uri.host.isNotEmpty &&
        (uri.host.contains('.') || uri.host == 'localhost');
    if (uri == null ||
        !uri.hasAuthority ||
        !validHost ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      return 'Entrez une adresse complète commençant par http:// ou https://.';
    }
    return null;
  }

  static String? dates({
    required DateTime? start,
    required DateTime? end,
    required String status,
    required DateTime today,
  }) {
    DateTime day(DateTime value) =>
        DateTime(value.year, value.month, value.day);
    if (start == null) return 'La date de début est obligatoire.';
    if (start.year < 1970) {
      return 'La date de début est trop ancienne.';
    }
    if (day(start).isAfter(day(today))) {
      return 'La date de début ne peut pas être dans le futur.';
    }
    if (end != null && day(end).isBefore(day(start))) {
      return 'La date de fin ne peut pas précéder la date de début.';
    }
    if (status == 'Terminé' && end == null) {
      return 'Un projet terminé doit avoir une date de fin.';
    }
    if ((status == 'En cours' || status == 'En pause') &&
        end != null &&
        day(end).isAfter(day(today))) {
      return 'Un projet non terminé ne peut pas avoir une date de fin future.';
    }
    return null;
  }

  static bool containsTechnology(List<String> values, String candidate) {
    final normalized = candidate.trim().toLowerCase();
    return normalized.isNotEmpty &&
        values.any((value) => value.trim().toLowerCase() == normalized);
  }
}
