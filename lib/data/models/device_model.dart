import '../../domain/entities/device.dart';

class DeviceModel extends Device {
  DeviceModel({
    required super.uuid,
    super.appVersion,
    super.osVersion,
    super.model,
  });

  factory DeviceModel.fromJson(Map<String, dynamic> json) {
    return DeviceModel(
      uuid: json['uuid'] as String,
      appVersion: json['app_version'] as String?,
      osVersion: json['os_version'] as String?,
      model: json['model'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uuid': uuid,
      'app_version': appVersion,
      'os_version': osVersion,
      'model': model,
    };
  }
}
