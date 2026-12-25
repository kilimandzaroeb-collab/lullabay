/// Profil użytkownika aplikacji Lullabay.
///
/// Uzupełniany na starcie (onboarding) i edytowalny w każdej chwili.
/// Zapisywany lokalnie (shared_preferences, JSON) — offline-first, bez konta.
/// Na podstawie profilu aplikacja dobiera adekwatne materiały z literatury.

/// Główny kontekst użytkownika: etap rodziny albo ogólne przeglądanie wiedzy.
/// `paused` wstrzymuje automatyczne treści etapowe bez zapisywania powodu.
enum ProfileStatus { pregnancy, baby, planning, knowledge, paused }

/// Płeć/perspektywa wybrana dobrowolnie do personalizacji treści.
enum ProfileGender { woman, man, other, preferNotToSay }

extension ProfileGenderX on ProfileGender {
  String get value {
    switch (this) {
      case ProfileGender.woman:
        return 'woman';
      case ProfileGender.man:
        return 'man';
      case ProfileGender.other:
        return 'other';
      case ProfileGender.preferNotToSay:
        return 'prefer_not_to_say';
    }
  }

  String get label {
    switch (this) {
      case ProfileGender.woman:
        return 'Kobieta';
      case ProfileGender.man:
        return 'Mężczyzna';
      case ProfileGender.other:
        return 'Inna';
      case ProfileGender.preferNotToSay:
        return 'Wolę nie podawać';
    }
  }
}

ProfileGender? profileGenderFromValue(String? value) {
  for (final gender in ProfileGender.values) {
    if (gender.value == value) return gender;
  }
  return null;
}

/// Rola, z której użytkownik korzysta z aplikacji.
enum ProfileRole {
  pregnantPerson,
  planningPerson,
  expectantFather,
  mother,
  father,
  partner,
  caregiver,
  supportingPerson,
  other,
  preferNotToSay,
}

extension ProfileRoleX on ProfileRole {
  String get value {
    switch (this) {
      case ProfileRole.pregnantPerson:
        return 'pregnant_person';
      case ProfileRole.planningPerson:
        return 'planning_person';
      case ProfileRole.expectantFather:
        return 'expectant_father';
      case ProfileRole.mother:
        return 'mother';
      case ProfileRole.father:
        return 'father';
      case ProfileRole.partner:
        return 'partner';
      case ProfileRole.caregiver:
        return 'caregiver';
      case ProfileRole.supportingPerson:
        return 'supporting_person';
      case ProfileRole.other:
        return 'other';
      case ProfileRole.preferNotToSay:
        return 'prefer_not_to_say';
    }
  }

  String get label {
    switch (this) {
      case ProfileRole.pregnantPerson:
        return 'Jestem w ciąży';
      case ProfileRole.planningPerson:
        return 'Planuję ciążę';
      case ProfileRole.expectantFather:
        return 'Jestem przyszłym tatą';
      case ProfileRole.mother:
        return 'Jestem mamą';
      case ProfileRole.father:
        return 'Jestem tatą';
      case ProfileRole.partner:
        return 'Jestem partnerem lub partnerką';
      case ProfileRole.caregiver:
        return 'Jestem opiekunem lub opiekunką';
      case ProfileRole.supportingPerson:
        return 'Wspieram bliską osobę';
      case ProfileRole.other:
        return 'Inna rola';
      case ProfileRole.preferNotToSay:
        return 'Wolę nie określać';
    }
  }
}

ProfileRole? profileRoleFromValue(String? value) {
  for (final role in ProfileRole.values) {
    if (role.value == value) return role;
  }
  return null;
}

List<ProfileRole> availableRolesFor(ProfileStatus status) {
  switch (status) {
    case ProfileStatus.pregnancy:
      return const [
        ProfileRole.pregnantPerson,
        ProfileRole.expectantFather,
        ProfileRole.partner,
        ProfileRole.supportingPerson,
        ProfileRole.other,
        ProfileRole.preferNotToSay,
      ];
    case ProfileStatus.baby:
      return const [
        ProfileRole.mother,
        ProfileRole.father,
        ProfileRole.caregiver,
        ProfileRole.partner,
        ProfileRole.supportingPerson,
        ProfileRole.other,
        ProfileRole.preferNotToSay,
      ];
    case ProfileStatus.planning:
      return const [
        ProfileRole.planningPerson,
        ProfileRole.expectantFather,
        ProfileRole.partner,
        ProfileRole.supportingPerson,
        ProfileRole.other,
        ProfileRole.preferNotToSay,
      ];
    case ProfileStatus.knowledge:
    case ProfileStatus.paused:
      return const [];
  }
}

extension ProfileStatusX on ProfileStatus {
  /// W trybie wstrzymania zachowujemy katalog, ale nie dopasowujemy treści
  /// automatycznie do ciąży ani do dat zapisanych wcześniej.
  bool get isGeneralMode =>
      this == ProfileStatus.knowledge || this == ProfileStatus.paused;

  bool get pausesPregnancyContent => this == ProfileStatus.paused;

  /// Wartość zapisywana w JSON.
  String get value {
    switch (this) {
      case ProfileStatus.pregnancy:
        return 'pregnancy';
      case ProfileStatus.baby:
        return 'baby';
      case ProfileStatus.planning:
        return 'planning';
      case ProfileStatus.knowledge:
        return 'knowledge';
      case ProfileStatus.paused:
        return 'paused';
    }
  }

  String get label {
    switch (this) {
      case ProfileStatus.pregnancy:
        return 'Ciąża';
      case ProfileStatus.baby:
        return 'Dziecko';
      case ProfileStatus.planning:
        return 'Planowanie';
      case ProfileStatus.knowledge:
        return 'Wiedza ogólna';
      case ProfileStatus.paused:
        return 'Treści wstrzymane';
    }
  }
}

/// Odtwarza status z wartości JSON (nieznane wartości → pregnancy).
ProfileStatus profileStatusFromValue(String? value) {
  switch (value) {
    case 'baby':
      return ProfileStatus.baby;
    case 'planning':
      return ProfileStatus.planning;
    case 'knowledge':
      return ProfileStatus.knowledge;
    case 'paused':
      return ProfileStatus.paused;
    case 'pregnancy':
    default:
      return ProfileStatus.pregnancy;
  }
}

/// Dostępne zainteresowania (potrzeby) do wyboru w onboardingu.
/// Na ich podstawie aplikacja dobiera widgety i materiały.
const List<String> availableInterests = [
  'Sen dziecka',
  'Karmienie piersią',
  'Żywienie',
  'Rozwój dziecka',
  'Zabawy i Montessori',
  'Przygotowanie do porodu',
  'Aktywność fizyczna',
  'Relacje i komunikacja',
  'Wsparcie partnerki i rola ojca',
];

class UserProfile {
  /// Na jakim etapie jest użytkownik.
  final ProfileStatus status;

  /// Dobrowolnie wybrana perspektywa do personalizacji treści.
  /// Null oznacza, że użytkownik jej nie podał lub ma starszy profil.
  final ProfileGender? gender;

  /// Rola użytkownika w wybranym etapie; null dla starszych profili.
  final ProfileRole? role;

  /// Przewidywany termin porodu (EDD) — dla statusu pregnancy.
  final DateTime? dueDate;

  /// Data urodzenia dziecka — dla statusu baby.
  final DateTime? birthDate;

  /// Deklarowane potrzeby / zainteresowania.
  final List<String> interests;

  /// Wzrost dziecka w cm — opcjonalnie, uzupełniany przez rodzica
  /// po wizycie u ginekologa (nadpisuje wartości średnie).
  final double? babyLengthCm;

  /// Waga dziecka w gramach — opcjonalnie, jak wyżej.
  final double? babyWeightG;

  /// Kiedy profil ostatnio zmieniono.
  final DateTime updatedAt;

  const UserProfile({
    required this.status,
    this.gender,
    this.role,
    this.dueDate,
    this.birthDate,
    this.interests = const [],
    this.babyLengthCm,
    this.babyWeightG,
    required this.updatedAt,
  });

  /// Highlight existing co-parenting and partner-support content only when a
  /// family stage is selected; gender does not imply a role in general-knowledge mode.
  bool get shouldHighlightCoParentingContent {
    if (status.isGeneralMode) return false;
    return (gender == ProfileGender.man && role != ProfileRole.pregnantPerson) ||
        role == ProfileRole.expectantFather ||
        role == ProfileRole.father;
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      status: profileStatusFromValue(json['status'] as String?),
      gender: profileGenderFromValue(json['gender'] as String?),
      role: profileRoleFromValue(json['role'] as String?),
      dueDate: json['dueDate'] != null
          ? DateTime.parse(json['dueDate'] as String)
          : null,
      birthDate: json['birthDate'] != null
          ? DateTime.parse(json['birthDate'] as String)
          : null,
      interests: (json['interests'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      babyLengthCm: (json['babyLengthCm'] as num?)?.toDouble(),
      babyWeightG: (json['babyWeightG'] as num?)?.toDouble(),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'status': status.value,
      'gender': gender?.value,
      'role': role?.value,
      'dueDate': dueDate?.toIso8601String(),
      'birthDate': birthDate?.toIso8601String(),
      'interests': interests,
      'babyLengthCm': babyLengthCm,
      'babyWeightG': babyWeightG,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  UserProfile copyWith({
    ProfileStatus? status,
    ProfileGender? gender,
    ProfileRole? role,
    DateTime? dueDate,
    DateTime? birthDate,
    List<String>? interests,
    double? babyLengthCm,
    double? babyWeightG,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      status: status ?? this.status,
      gender: gender ?? this.gender,
      role: role ?? this.role,
      dueDate: dueDate ?? this.dueDate,
      birthDate: birthDate ?? this.birthDate,
      interests: interests ?? this.interests,
      babyLengthCm: babyLengthCm ?? this.babyLengthCm,
      babyWeightG: babyWeightG ?? this.babyWeightG,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
