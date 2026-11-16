import 'package:equatable/equatable.dart';

class Pokemon extends Equatable {
  const Pokemon({
    required this.id,
    required this.name,
    required this.types,
    this.imageUrl,
  });

  final int id;
  final String name;
  final List<String> types;
  final String? imageUrl;

  @override
  List<Object?> get props => [id, name, types, imageUrl];
}
