// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_settings.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class AppSettingsAdapter extends TypeAdapter<AppSettings> {
  @override
  final int typeId = 21;

  @override
  AppSettings read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return AppSettings(
      isAppLockEnabled: fields[0] as bool,
      pinCode: fields[1] as String?,
      isBiometricEnabled: fields[2] as bool,
      isDarkMode: fields[3] as bool,
      defaultReminderTime: fields[4] as String,
      autoMarkCompleted: fields[5] as bool,
      showNotifications: fields[6] as bool,
      dateFormat: fields[7] as String,
      currencySymbol: fields[8] as String,
      autoLockTimer: fields[9] as AutoLockTimer,
      sessionTimeoutMinutes: fields[10] as int,
      isDataEncrypted: fields[11] as bool,
      lastLoginTime: fields[12] as DateTime?,
      lastLoginDevice: fields[13] as String?,
      paymentPendingAlerts: fields[14] as bool,
      lowBalanceAlerts: fields[15] as bool,
      customerFollowUpAlerts: fields[16] as bool,
      notificationSound: fields[17] as bool,
      notificationVibration: fields[18] as bool,
      customReminderHours: fields[19] as String,
      autoPaymentReminder: fields[20] as bool,
      autoStatusUpdate: fields[21] as bool,
      smartSuggestions: fields[22] as bool,
      autoBackupEnabled: fields[23] as bool,
      backupFrequency: fields[24] as BackupFrequency,
      cloudSyncEnabled: fields[25] as bool,
      preferredExportFormat: fields[26] as String,
      businessName: fields[27] as String?,
      businessPhone: fields[28] as String?,
      upiId: fields[29] as String?,
      defaultTicketCharges: fields[30] as double?,
      themeMode: fields[31] as ThemeMode,
      accentColor: fields[32] as AccentColor,
      fontSize: fields[33] as FontSize,
    );
  }

  @override
  void write(BinaryWriter writer, AppSettings obj) {
    writer
      ..writeByte(34)
      ..writeByte(0)
      ..write(obj.isAppLockEnabled)
      ..writeByte(1)
      ..write(obj.pinCode)
      ..writeByte(2)
      ..write(obj.isBiometricEnabled)
      ..writeByte(3)
      ..write(obj.isDarkMode)
      ..writeByte(4)
      ..write(obj.defaultReminderTime)
      ..writeByte(5)
      ..write(obj.autoMarkCompleted)
      ..writeByte(6)
      ..write(obj.showNotifications)
      ..writeByte(7)
      ..write(obj.dateFormat)
      ..writeByte(8)
      ..write(obj.currencySymbol)
      ..writeByte(9)
      ..write(obj.autoLockTimer)
      ..writeByte(10)
      ..write(obj.sessionTimeoutMinutes)
      ..writeByte(11)
      ..write(obj.isDataEncrypted)
      ..writeByte(12)
      ..write(obj.lastLoginTime)
      ..writeByte(13)
      ..write(obj.lastLoginDevice)
      ..writeByte(14)
      ..write(obj.paymentPendingAlerts)
      ..writeByte(15)
      ..write(obj.lowBalanceAlerts)
      ..writeByte(16)
      ..write(obj.customerFollowUpAlerts)
      ..writeByte(17)
      ..write(obj.notificationSound)
      ..writeByte(18)
      ..write(obj.notificationVibration)
      ..writeByte(19)
      ..write(obj.customReminderHours)
      ..writeByte(20)
      ..write(obj.autoPaymentReminder)
      ..writeByte(21)
      ..write(obj.autoStatusUpdate)
      ..writeByte(22)
      ..write(obj.smartSuggestions)
      ..writeByte(23)
      ..write(obj.autoBackupEnabled)
      ..writeByte(24)
      ..write(obj.backupFrequency)
      ..writeByte(25)
      ..write(obj.cloudSyncEnabled)
      ..writeByte(26)
      ..write(obj.preferredExportFormat)
      ..writeByte(27)
      ..write(obj.businessName)
      ..writeByte(28)
      ..write(obj.businessPhone)
      ..writeByte(29)
      ..write(obj.upiId)
      ..writeByte(30)
      ..write(obj.defaultTicketCharges)
      ..writeByte(31)
      ..write(obj.themeMode)
      ..writeByte(32)
      ..write(obj.accentColor)
      ..writeByte(33)
      ..write(obj.fontSize);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppSettingsAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class AutoLockTimerAdapter extends TypeAdapter<AutoLockTimer> {
  @override
  final int typeId = 22;

  @override
  AutoLockTimer read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return AutoLockTimer.immediately;
      case 1:
        return AutoLockTimer.thirtySeconds;
      case 2:
        return AutoLockTimer.oneMinute;
      case 3:
        return AutoLockTimer.fiveMinutes;
      default:
        return AutoLockTimer.immediately;
    }
  }

  @override
  void write(BinaryWriter writer, AutoLockTimer obj) {
    switch (obj) {
      case AutoLockTimer.immediately:
        writer.writeByte(0);
        break;
      case AutoLockTimer.thirtySeconds:
        writer.writeByte(1);
        break;
      case AutoLockTimer.oneMinute:
        writer.writeByte(2);
        break;
      case AutoLockTimer.fiveMinutes:
        writer.writeByte(3);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AutoLockTimerAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class BackupFrequencyAdapter extends TypeAdapter<BackupFrequency> {
  @override
  final int typeId = 30;

  @override
  BackupFrequency read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return BackupFrequency.daily;
      case 1:
        return BackupFrequency.weekly;
      default:
        return BackupFrequency.daily;
    }
  }

  @override
  void write(BinaryWriter writer, BackupFrequency obj) {
    switch (obj) {
      case BackupFrequency.daily:
        writer.writeByte(0);
        break;
      case BackupFrequency.weekly:
        writer.writeByte(1);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BackupFrequencyAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class ThemeModeAdapter extends TypeAdapter<ThemeMode> {
  @override
  final int typeId = 31;

  @override
  ThemeMode read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return ThemeMode.dark;
      case 1:
        return ThemeMode.light;
      case 2:
        return ThemeMode.system;
      default:
        return ThemeMode.dark;
    }
  }

  @override
  void write(BinaryWriter writer, ThemeMode obj) {
    switch (obj) {
      case ThemeMode.dark:
        writer.writeByte(0);
        break;
      case ThemeMode.light:
        writer.writeByte(1);
        break;
      case ThemeMode.system:
        writer.writeByte(2);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ThemeModeAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class AccentColorAdapter extends TypeAdapter<AccentColor> {
  @override
  final int typeId = 32;

  @override
  AccentColor read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return AccentColor.purple;
      case 1:
        return AccentColor.blue;
      case 2:
        return AccentColor.green;
      default:
        return AccentColor.purple;
    }
  }

  @override
  void write(BinaryWriter writer, AccentColor obj) {
    switch (obj) {
      case AccentColor.purple:
        writer.writeByte(0);
        break;
      case AccentColor.blue:
        writer.writeByte(1);
        break;
      case AccentColor.green:
        writer.writeByte(2);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AccentColorAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class FontSizeAdapter extends TypeAdapter<FontSize> {
  @override
  final int typeId = 33;

  @override
  FontSize read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return FontSize.small;
      case 1:
        return FontSize.medium;
      case 2:
        return FontSize.large;
      default:
        return FontSize.small;
    }
  }

  @override
  void write(BinaryWriter writer, FontSize obj) {
    switch (obj) {
      case FontSize.small:
        writer.writeByte(0);
        break;
      case FontSize.medium:
        writer.writeByte(1);
        break;
      case FontSize.large:
        writer.writeByte(2);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FontSizeAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
