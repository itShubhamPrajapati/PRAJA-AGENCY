import 'package:hive/hive.dart';

part 'app_settings.g.dart';

/// Auto lock timer options
@HiveType(typeId: 22)
enum AutoLockTimer {
  @HiveField(0)
  immediately,
  @HiveField(1)
  thirtySeconds,
  @HiveField(2)
  oneMinute,
  @HiveField(3)
  fiveMinutes,
}

/// Backup frequency
@HiveType(typeId: 30)
enum BackupFrequency {
  @HiveField(0)
  daily,
  @HiveField(1)
  weekly,
}

/// App theme mode
@HiveType(typeId: 31)
enum ThemeMode {
  @HiveField(0)
  dark,
  @HiveField(1)
  light,
  @HiveField(2)
  system,
}

/// Accent color options
@HiveType(typeId: 32)
enum AccentColor {
  @HiveField(0)
  purple,
  @HiveField(1)
  blue,
  @HiveField(2)
  green,
}

/// Font size options
@HiveType(typeId: 33)
enum FontSize {
  @HiveField(0)
  small,
  @HiveField(1)
  medium,
  @HiveField(2)
  large,
}

/// App settings model for storing app configuration
@HiveType(typeId: 21)
class AppSettings extends HiveObject {
  @HiveField(0)
  bool isAppLockEnabled;
  @HiveField(1)
  String? pinCode;
  @HiveField(2)
  bool isBiometricEnabled;
  @HiveField(3)
  bool isDarkMode;
  @HiveField(4)
  String defaultReminderTime;
  @HiveField(5)
  bool autoMarkCompleted;
  @HiveField(6)
  bool showNotifications;
  @HiveField(7)
  String dateFormat;
  @HiveField(8)
  String currencySymbol;

  // NEW: Security enhancements
  @HiveField(9)
  AutoLockTimer autoLockTimer;
  @HiveField(10)
  int sessionTimeoutMinutes;
  @HiveField(11)
  bool isDataEncrypted;
  @HiveField(12)
  DateTime? lastLoginTime;
  @HiveField(13)
  String? lastLoginDevice;

  // NEW: Notification enhancements
  @HiveField(14)
  bool paymentPendingAlerts;
  @HiveField(15)
  bool lowBalanceAlerts;
  @HiveField(16)
  bool customerFollowUpAlerts;
  @HiveField(17)
  bool notificationSound;
  @HiveField(18)
  bool notificationVibration;
  @HiveField(19)
  String customReminderHours;

  // NEW: Automation
  @HiveField(20)
  bool autoPaymentReminder;
  @HiveField(21)
  bool autoStatusUpdate;
  @HiveField(22)
  bool smartSuggestions;

  // NEW: Data Management
  @HiveField(23)
  bool autoBackupEnabled;
  @HiveField(24)
  BackupFrequency backupFrequency;
  @HiveField(25)
  bool cloudSyncEnabled;
  @HiveField(26)
  String preferredExportFormat;

  // NEW: Business Profile
  @HiveField(27)
  String? businessName;
  @HiveField(28)
  String? businessPhone;
  @HiveField(29)
  String? upiId;
  @HiveField(30)
  double? defaultTicketCharges;

  // NEW: Appearance
  @HiveField(31)
  ThemeMode themeMode;
  @HiveField(32)
  AccentColor accentColor;
  @HiveField(33)
  FontSize fontSize;

  AppSettings({
    this.isAppLockEnabled = false,
    this.pinCode,
    this.isBiometricEnabled = false,
    this.isDarkMode = true,
    this.defaultReminderTime = '6',
    this.autoMarkCompleted = true,
    this.showNotifications = true,
    this.dateFormat = 'dd-MM-yyyy',
    this.currencySymbol = '₹',
    this.autoLockTimer = AutoLockTimer.oneMinute,
    this.sessionTimeoutMinutes = 5,
    this.isDataEncrypted = true,
    this.lastLoginTime,
    this.lastLoginDevice,
    this.paymentPendingAlerts = true,
    this.lowBalanceAlerts = true,
    this.customerFollowUpAlerts = true,
    this.notificationSound = true,
    this.notificationVibration = true,
    this.customReminderHours = '6',
    this.autoPaymentReminder = false,
    this.autoStatusUpdate = true,
    this.smartSuggestions = false,
    this.autoBackupEnabled = false,
    this.backupFrequency = BackupFrequency.daily,
    this.cloudSyncEnabled = false,
    this.preferredExportFormat = 'json',
    this.businessName,
    this.businessPhone,
    this.upiId,
    this.defaultTicketCharges,
    this.themeMode = ThemeMode.dark,
    this.accentColor = AccentColor.purple,
    this.fontSize = FontSize.medium,
  });

  /// Convert settings to map for database storage
  Map<String, dynamic> toMap() {
    return {
      'isAppLockEnabled': isAppLockEnabled ? 1 : 0,
      'pinCode': pinCode,
      'isBiometricEnabled': isBiometricEnabled ? 1 : 0,
      'isDarkMode': isDarkMode ? 1 : 0,
      'defaultReminderTime': defaultReminderTime,
      'autoMarkCompleted': autoMarkCompleted ? 1 : 0,
      'showNotifications': showNotifications ? 1 : 0,
      'dateFormat': dateFormat,
      'currencySymbol': currencySymbol,
      'autoLockTimer': autoLockTimer.index,
      'sessionTimeoutMinutes': sessionTimeoutMinutes,
      'isDataEncrypted': isDataEncrypted ? 1 : 0,
      'lastLoginTime': lastLoginTime?.toIso8601String(),
      'lastLoginDevice': lastLoginDevice,
      'paymentPendingAlerts': paymentPendingAlerts ? 1 : 0,
      'lowBalanceAlerts': lowBalanceAlerts ? 1 : 0,
      'customerFollowUpAlerts': customerFollowUpAlerts ? 1 : 0,
      'notificationSound': notificationSound ? 1 : 0,
      'notificationVibration': notificationVibration ? 1 : 0,
      'customReminderHours': customReminderHours,
      'autoPaymentReminder': autoPaymentReminder ? 1 : 0,
      'autoStatusUpdate': autoStatusUpdate ? 1 : 0,
      'smartSuggestions': smartSuggestions ? 1 : 0,
      'autoBackupEnabled': autoBackupEnabled ? 1 : 0,
      'backupFrequency': backupFrequency.index,
      'cloudSyncEnabled': cloudSyncEnabled ? 1 : 0,
      'preferredExportFormat': preferredExportFormat,
      'businessName': businessName,
      'businessPhone': businessPhone,
      'upiId': upiId,
      'defaultTicketCharges': defaultTicketCharges,
      'themeMode': themeMode.index,
      'accentColor': accentColor.index,
      'fontSize': fontSize.index,
    };
  }

  /// Create settings from database map
  factory AppSettings.fromMap(Map<String, dynamic> map) {
    return AppSettings(
      isAppLockEnabled: (map['isAppLockEnabled'] as int?) == 1,
      pinCode: map['pinCode'] as String?,
      isBiometricEnabled: (map['isBiometricEnabled'] as int?) == 1,
      isDarkMode: (map['isDarkMode'] as int?) == 1,
      defaultReminderTime: map['defaultReminderTime'] as String? ?? '6',
      autoMarkCompleted: (map['autoMarkCompleted'] as int?) == 1,
      showNotifications: (map['showNotifications'] as int?) == 1,
      dateFormat: map['dateFormat'] as String? ?? 'dd-MM-yyyy',
      currencySymbol: map['currencySymbol'] as String? ?? '₹',
      autoLockTimer: AutoLockTimer.values[map['autoLockTimer'] as int? ?? 1],
      sessionTimeoutMinutes: map['sessionTimeoutMinutes'] as int? ?? 5,
      isDataEncrypted: (map['isDataEncrypted'] as int?) == 1,
      lastLoginTime: map['lastLoginTime'] != null ? DateTime.parse(map['lastLoginTime'] as String) : null,
      lastLoginDevice: map['lastLoginDevice'] as String?,
      paymentPendingAlerts: (map['paymentPendingAlerts'] as int?) == 1,
      lowBalanceAlerts: (map['lowBalanceAlerts'] as int?) == 1,
      customerFollowUpAlerts: (map['customerFollowUpAlerts'] as int?) == 1,
      notificationSound: (map['notificationSound'] as int?) == 1,
      notificationVibration: (map['notificationVibration'] as int?) == 1,
      customReminderHours: map['customReminderHours'] as String? ?? '6',
      autoPaymentReminder: (map['autoPaymentReminder'] as int?) == 1,
      autoStatusUpdate: (map['autoStatusUpdate'] as int?) == 1,
      smartSuggestions: (map['smartSuggestions'] as int?) == 1,
      autoBackupEnabled: (map['autoBackupEnabled'] as int?) == 1,
      backupFrequency: BackupFrequency.values[map['backupFrequency'] as int? ?? 0],
      cloudSyncEnabled: (map['cloudSyncEnabled'] as int?) == 1,
      preferredExportFormat: map['preferredExportFormat'] as String? ?? 'json',
      businessName: map['businessName'] as String?,
      businessPhone: map['businessPhone'] as String?,
      upiId: map['upiId'] as String?,
      defaultTicketCharges: map['defaultTicketCharges'] as double?,
      themeMode: ThemeMode.values[map['themeMode'] as int? ?? 0],
      accentColor: AccentColor.values[map['accentColor'] as int? ?? 0],
      fontSize: FontSize.values[map['fontSize'] as int? ?? 1],
    );
  }

  /// Create a copy of settings with updated fields
  AppSettings copyWith({
    bool? isAppLockEnabled,
    String? pinCode,
    bool? isBiometricEnabled,
    bool? isDarkMode,
    String? defaultReminderTime,
    bool? autoMarkCompleted,
    bool? showNotifications,
    String? dateFormat,
    String? currencySymbol,
    AutoLockTimer? autoLockTimer,
    int? sessionTimeoutMinutes,
    bool? isDataEncrypted,
    DateTime? lastLoginTime,
    String? lastLoginDevice,
    bool? paymentPendingAlerts,
    bool? lowBalanceAlerts,
    bool? customerFollowUpAlerts,
    bool? notificationSound,
    bool? notificationVibration,
    String? customReminderHours,
    bool? autoPaymentReminder,
    bool? autoStatusUpdate,
    bool? smartSuggestions,
    bool? autoBackupEnabled,
    BackupFrequency? backupFrequency,
    bool? cloudSyncEnabled,
    String? preferredExportFormat,
    String? businessName,
    String? businessPhone,
    String? upiId,
    double? defaultTicketCharges,
    ThemeMode? themeMode,
    AccentColor? accentColor,
    FontSize? fontSize,
  }) {
    return AppSettings(
      isAppLockEnabled: isAppLockEnabled ?? this.isAppLockEnabled,
      pinCode: pinCode ?? this.pinCode,
      isBiometricEnabled: isBiometricEnabled ?? this.isBiometricEnabled,
      isDarkMode: isDarkMode ?? this.isDarkMode,
      defaultReminderTime: defaultReminderTime ?? this.defaultReminderTime,
      autoMarkCompleted: autoMarkCompleted ?? this.autoMarkCompleted,
      showNotifications: showNotifications ?? this.showNotifications,
      dateFormat: dateFormat ?? this.dateFormat,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      autoLockTimer: autoLockTimer ?? this.autoLockTimer,
      sessionTimeoutMinutes: sessionTimeoutMinutes ?? this.sessionTimeoutMinutes,
      isDataEncrypted: isDataEncrypted ?? this.isDataEncrypted,
      lastLoginTime: lastLoginTime ?? this.lastLoginTime,
      lastLoginDevice: lastLoginDevice ?? this.lastLoginDevice,
      paymentPendingAlerts: paymentPendingAlerts ?? this.paymentPendingAlerts,
      lowBalanceAlerts: lowBalanceAlerts ?? this.lowBalanceAlerts,
      customerFollowUpAlerts: customerFollowUpAlerts ?? this.customerFollowUpAlerts,
      notificationSound: notificationSound ?? this.notificationSound,
      notificationVibration: notificationVibration ?? this.notificationVibration,
      customReminderHours: customReminderHours ?? this.customReminderHours,
      autoPaymentReminder: autoPaymentReminder ?? this.autoPaymentReminder,
      autoStatusUpdate: autoStatusUpdate ?? this.autoStatusUpdate,
      smartSuggestions: smartSuggestions ?? this.smartSuggestions,
      autoBackupEnabled: autoBackupEnabled ?? this.autoBackupEnabled,
      backupFrequency: backupFrequency ?? this.backupFrequency,
      cloudSyncEnabled: cloudSyncEnabled ?? this.cloudSyncEnabled,
      preferredExportFormat: preferredExportFormat ?? this.preferredExportFormat,
      businessName: businessName ?? this.businessName,
      businessPhone: businessPhone ?? this.businessPhone,
      upiId: upiId ?? this.upiId,
      defaultTicketCharges: defaultTicketCharges ?? this.defaultTicketCharges,
      themeMode: themeMode ?? this.themeMode,
      accentColor: accentColor ?? this.accentColor,
      fontSize: fontSize ?? this.fontSize,
    );
  }
}
