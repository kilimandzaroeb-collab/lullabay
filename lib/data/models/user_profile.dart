/// Profil użytkownika aplikacji Lullabay.
///
/// Uzupełniany na starcie (onboarding) i edytowalny w każdej chwili.
/// Zapisywany lokalnie (shared_preferences, JSON) — offline-first, bez konta.
/// Na podstawie profilu aplikacja dobiera adekwatne materiały z literatury.

/// Status użytkownika — na jakim etapie jest.
enum ProfileStatus { pregnancy, baby, planning }

extension ProfileStatusX on ProfileStatus {
  /// Wartość zapisywana w JSON.
  String get value {
    switch (this) {
      case ProfileStatus.pregnancy:
        return 'pregnancy';
      case ProfileStatus.baby:
        return 'baby';
      case ProfileStatus.planning:
        return 'planning';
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
];

class UserProfile {
  /// Na jakim etapie jest użytkownik.
  final ProfileStatus status;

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
    this.dueDate,
    this.birthDate,
    this.interests = const [],
    this.babyLengthCm,
    this.babyWeightG,
    required this.updatedAt,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      status: profileStatusFromValue(json['status'] as String?),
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
    DateTime? dueDate,
    DateTime? birthDate,
    List<String>? interests,
    double? babyLengthCm,
    double? babyWeightG,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      status: status ?? this.status,
      dueDate: dueDate ?? this.dueDate,
      birthDate: birthDate ?? this.birthDate,
      interests: interests ?? this.interests,
      babyLengthCm: babyLengthCm ?? this.babyLengthCm,
      babyWeightG: babyWeightG ?? this.babyWeightG,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
