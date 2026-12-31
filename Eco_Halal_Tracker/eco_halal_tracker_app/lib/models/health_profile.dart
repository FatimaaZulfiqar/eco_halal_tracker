class UserHealthRequirements {
  const UserHealthRequirements({
    this.hasDiabetes = false,
    this.hasHighCholesterol = false,
    this.managingWeight = false,
  });

  final bool hasDiabetes;
  final bool hasHighCholesterol;
  final bool managingWeight;

  bool get hasAnyPreference =>
      hasDiabetes || hasHighCholesterol || managingWeight;

  UserHealthRequirements copyWith({
    bool? hasDiabetes,
    bool? hasHighCholesterol,
    bool? managingWeight,
  }) {
    return UserHealthRequirements(
      hasDiabetes: hasDiabetes ?? this.hasDiabetes,
      hasHighCholesterol: hasHighCholesterol ?? this.hasHighCholesterol,
      managingWeight: managingWeight ?? this.managingWeight,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'hasDiabetes': hasDiabetes,
      'hasHighCholesterol': hasHighCholesterol,
      'managingWeight': managingWeight,
    };
  }

  factory UserHealthRequirements.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const UserHealthRequirements();

    return UserHealthRequirements(
      hasDiabetes: _readBool(
        map,
        'hasDiabetes',
        legacyKey: 'diabeticFriendly',
      ),
      hasHighCholesterol: _readBool(
        map,
        'hasHighCholesterol',
        legacyKey: 'cholesterolFriendly',
      ),
      managingWeight: _readBool(
        map,
        'managingWeight',
        legacyKey: 'obesityFriendly',
      ),
    );
  }

  static bool _readBool(
    Map<String, dynamic> map,
    String key, {
    required String legacyKey,
  }) {
    final value = map[key] ?? map[legacyKey];
    return value is bool ? value : false;
  }
}
