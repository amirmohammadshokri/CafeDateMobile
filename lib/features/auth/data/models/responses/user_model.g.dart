// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UserModel _$UserModelFromJson(Map<String, dynamic> json) => UserModel(
  publicId: json['publicId'] as String,
  userName: json['userName'] as String,
  roles: (json['roles'] as List<dynamic>).map((e) => e as String).toList(),
  permissions: (json['permissions'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
  registrationPath: (json['registrationPath'] as num?)?.toInt() ?? 1,
);

Map<String, dynamic> _$UserModelToJson(UserModel instance) => <String, dynamic>{
  'publicId': instance.publicId,
  'userName': instance.userName,
  'roles': instance.roles,
  'permissions': instance.permissions,
  'registrationPath': instance.registrationPath,
};
