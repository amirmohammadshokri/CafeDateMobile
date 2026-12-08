import 'package:json_annotation/json_annotation.dart';
part 'user_model.g.dart';

@JsonSerializable()
class UserModel {
  const UserModel({
    required this.publicId,
    required this.userName,
    required this.roles,
    required this.permissions,
  });
  final String publicId;
  final String userName;
  final List<String> roles;
  final List<String> permissions;
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return _$UserModelFromJson(json);
  }
}
