import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

part 'passenger.g.dart';

@HiveType(typeId: 15)
enum Gender {
  @HiveField(0) male,
  @HiveField(1) female,
  @HiveField(2) other,
}

extension GenderExtension on Gender {
  String get displayName {
    switch (this) {
      case Gender.male:
        return 'Male';
      case Gender.female:
        return 'Female';
      case Gender.other:
        return 'Other';
    }
  }
}

@HiveType(typeId: 14)
class Passenger extends HiveObject {
  @HiveField(0)
  final String id;
  @HiveField(1)
  String customerId;
  @HiveField(2)
  String name;
  @HiveField(3)
  int age;
  @HiveField(4)
  Gender gender;

  Passenger({
    String? id,
    this.customerId = '',
    required this.name,
    required this.age,
    required this.gender,
  }) : id = id ?? const Uuid().v4();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'customerId': customerId,
      'name': name,
      'age': age,
      'gender': gender.index,
    };
  }

  factory Passenger.fromMap(Map<String, dynamic> map) {
    return Passenger(
      id: map['id'] as String,
      customerId: map['customerId'] as String? ?? '',
      name: map['name'] as String,
      age: map['age'] as int,
      gender: Gender.values[map['gender'] as int],
    );
  }

  Map<String, dynamic> toJson() => toMap();

  factory Passenger.fromJson(Map<String, dynamic> json) => Passenger.fromMap(json);

  Passenger copyWith({
    String? customerId,
    String? name,
    int? age,
    Gender? gender,
  }) {
    return Passenger(
      id: id,
      customerId: customerId ?? this.customerId,
      name: name ?? this.name,
      age: age ?? this.age,
      gender: gender ?? this.gender,
    );
  }

  @override
  String toString() {
    return 'Passenger(id: $id, customerId: $customerId, name: $name, age: $age, gender: ${gender.displayName})';
  }
}