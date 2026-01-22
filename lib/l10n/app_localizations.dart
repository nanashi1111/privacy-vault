import 'package:flutter/material.dart';

class AppLocalizations {
  final Locale locale;
  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  String _t(String key) {
    final code = locale.countryCode != null
        ? '${locale.languageCode}_${locale.countryCode}'
        : locale.languageCode;
    return _translations[code]?[key] ??
        _translations[locale.languageCode]?[key] ??
        _translations['en']![key] ??
        key;
  }

  // ── Navigation & Tabs ──
  String get vault => _t('vault');
  String get notes => _t('notes');
  String get recycleBin => _t('recycleBin');
  String get settings => _t('settings');
  String get about => _t('about');
  String get yourSecretsGuarded => _t('yourSecretsGuarded');

  // ── Settings Main ──
  String get general => _t('general');
  String get safe => _t('safe');
  String get disguiseIcon => _t('disguiseIcon');
  String get privateCamera => _t('privateCamera');
  String get advanced => _t('advanced');
  String get retrieveLostFiles => _t('retrieveLostFiles');
  String get restoreOldVersionData => _t('restoreOldVersionData');
  String get backUp => _t('backUp');
  String get deviceMigration => _t('deviceMigration');
  String get deviceMigrationWifi => _t('deviceMigrationWifi');
  String get changeLanguage => _t('changeLanguage');
  String get share => _t('share');
  String get clearCache => _t('clearCache');
  String get clearMemory => _t('clearMemory');

  // ── Common Actions ──
  String get cancel => _t('cancel');
  String get delete => _t('delete');
  String get remove => _t('remove');
  String get restore => _t('restore');
  String get save => _t('save');
  String get create => _t('create');
  String get change => _t('change');
  String get clear => _t('clear');
  String get apply => _t('apply');
  String get ok => _t('ok');
  String get undo => _t('undo');
  String get edit => _t('edit');
  String get selectAll => _t('selectAll');
  String get back => _t('back');
  String get menu => _t('menu');

  // ── Vault Screen ──
  String get pictures => _t('pictures');
  String get videos => _t('videos');
  String get files => _t('files');
  String get createNewFolder => _t('createNewFolder');
  String get folderName => _t('folderName');
  String get folderAlreadyExists => _t('folderAlreadyExists');
  String get deleteFolder => _t('deleteFolder');
  String get storageUsage => _t('storageUsage');

  // ── Vault Folder Screen ──
  String get hide => _t('hide');
  String get encrypt => _t('encrypt');
  String get encrypted => _t('encrypted');
  String get hidden => _t('hidden');
  String get selected => _t('selected');
  String get removeFiles => _t('removeFiles');
  String get movedToRecycleBin => _t('movedToRecycleBin');
  String get restoreToDevice => _t('restoreToDevice');
  String noFilesIn(String folder) => _t('noFilesIn').replaceAll('{folder}', folder);
  String get tapToPickFiles => _t('tapToPickFiles');
  String filesCount(int count) => '$count ${_t('filesUnit')}';
  String filesMovedToRecycleBin(int count) =>
      '$count ${_t('filesUnit')} ${_t('movedToRecycleBin')}';
  String filesRestored(int success, int total) =>
      '$success ${_t('of')} $total ${_t('filesUnit')} ${_t('restoredToDownloads')}';
  String moveToRecycleBinConfirm(int count) =>
      '${_t('moveToRecycleBinQ').replaceAll('{count}', '$count')}';

  // ── File Browser ──
  String get selectFiles => _t('selectFiles');
  String get moveToVault => _t('moveToVault');
  String get noFilesFound => _t('noFilesFound');
  String get noMediaFiles => _t('noMediaFiles');
  String get all => _t('all');
  String get images => _t('images');
  String get audio => _t('audio');
  String get document => _t('document');
  String filesSelected(int count) => '$count ${_t('filesUnit')} ${_t('selected')}';
  String encryptingFiles(int count) =>
      '${_t('encrypting')} $count ${_t('filesUnit')}...';
  String get filesWillBeRemoved => _t('filesWillBeRemoved');

  // ── File Viewer ──
  String get deleteFile => _t('deleteFile');
  String get decryptionFailed => _t('decryptionFailed');
  String get unknownError => _t('unknownError');
  String get videoPreviewUnavailable => _t('videoPreviewUnavailable');
  String get videoPreviewMsg => _t('videoPreviewMsg');
  String get audioUnavailable => _t('audioUnavailable');
  String get audioUnavailableMsg => _t('audioUnavailableMsg');
  String get docPreviewUnavailable => _t('docPreviewUnavailable');
  String get docPreviewMsg => _t('docPreviewMsg');
  String get archiveHidden => _t('archiveHidden');
  String get archiveHiddenMsg => _t('archiveHiddenMsg');
  String get previewNotAvailable => _t('previewNotAvailable');
  String get previewNotAvailableMsg => _t('previewNotAvailableMsg');
  String get cannotRenderImage => _t('cannotRenderImage');
  String get cannotRenderImageMsg => _t('cannotRenderImageMsg');
  String get fileRestoredToDownloads => _t('fileRestoredToDownloads');
  String get failedToRestoreFile => _t('failedToRestoreFile');
  String changeModeConfirm(String mode) =>
      '${_t('changeTo')} $mode?';
  String modeChangedTo(String mode) =>
      '${_t('modeChangedTo')} $mode';

  // ── Calculator ──
  String get calculator => _t('calculator');
  String get history => _t('history');
  String get passwordRecoveryTriggered => _t('passwordRecoveryTriggered');

  // ── Notes ──
  String get searchNotes => _t('searchNotes');
  String get noNotesYet => _t('noNotesYet');
  String get tapToCreateNote => _t('tapToCreateNote');
  String get noMatchingNotes => _t('noMatchingNotes');
  String get tryDifferentSearch => _t('tryDifferentSearch');
  String get justNow => _t('justNow');
  String minutesAgo(int n) => '$n ${n == 1 ? _t('minuteAgo') : _t('minutesAgo')}';
  String hoursAgo(int n) => '$n ${n == 1 ? _t('hourAgo') : _t('hoursAgo')}';
  String daysAgo(int n) => '$n ${n == 1 ? _t('dayAgo') : _t('daysAgo')}';
  String monthsAgo(int n) => '$n ${n == 1 ? _t('monthAgo') : _t('monthsAgo')}';
  String yearsAgo(int n) => '$n ${n == 1 ? _t('yearAgo') : _t('yearsAgo')}';

  // ── Browser ──

  // ── Recycle Bin ──
  String get recycleBinEmpty => _t('recycleBinEmpty');
  String get deletedFilesAppearHere => _t('deletedFilesAppearHere');
  String get emptyRecycleBin => _t('emptyRecycleBin');
  String get deleteAll => _t('deleteAll');
  String get autoDeleteWarning => _t('autoDeleteWarning');
  String get permanentlyDeleted => _t('permanentlyDeleted');
  String get noteRestored => _t('noteRestored');
  String get recycleBinEmptied => _t('recycleBinEmptied');
  String fileRestoredTo(String folder) =>
      '${_t('fileRestoredTo')} $folder';
  String get advertisement => _t('advertisement');

  // ── Permission Screen ──
  String get secureAccessRequired => _t('secureAccessRequired');
  String get permissionDesc => _t('permissionDesc');
  String get storageAccess => _t('storageAccess');
  String get storageAccessDesc => _t('storageAccessDesc');
  String get cameraAccess => _t('cameraAccess');
  String get cameraAccessDesc => _t('cameraAccessDesc');
  String get mediaAccess => _t('mediaAccess');
  String get mediaAccessDesc => _t('mediaAccessDesc');
  String get grantPermissions => _t('grantPermissions');
  String get permissionsRequired => _t('permissionsRequired');
  String get permissionRequired => _t('permissionRequired');
  String get openSettings => _t('openSettings');
  String get allPermissionsRequired => _t('allPermissionsRequired');
  String get enableInDeviceSettings => _t('enableInDeviceSettings');

  // ── General Settings ──
  String get themeManager => _t('themeManager');
  String get recycleBinSetting => _t('recycleBinSetting');
  String get recycleBinDesc => _t('recycleBinDesc');
  String get showHighestQuality => _t('showHighestQuality');
  String get slideshowInterval => _t('slideshowInterval');
  String get sec => _t('sec');
  String get slideshowTransition => _t('slideshowTransition');
  String get slideshowRandomPlay => _t('slideshowRandomPlay');
  String get shakeClose => _t('shakeClose');
  String get shakeCloseDesc => _t('shakeCloseDesc');
  String get playVideoMode => _t('playVideoMode');
  String get playVideoModeDesc => _t('playVideoModeDesc');
  String get selectEncryptionMode => _t('selectEncryptionMode');
  String get encryptionModeDesc => _t('encryptionModeDesc');
  String get hiddenModeDesc => _t('hiddenModeDesc');
  String get folderRecommendation => _t('folderRecommendation');
  String themeSetRestart(String theme) =>
      '${_t('themeSetRestart').replaceAll('{theme}', theme)}';
  String get natural => _t('natural');
  String get fade => _t('fade');
  String get slide => _t('slide');
  String get zoom => _t('zoom');
  String get alwaysAsk => _t('alwaysAsk');
  String get encryption => _t('encryption');

  // ── Safe Settings ──
  String get lockType => _t('lockType');
  String get passwordRecoveryQuestion => _t('passwordRecoveryQuestion');
  String get screenOffAction => _t('screenOffAction');
  String get screenOffActionDesc => _t('screenOffActionDesc');
  String get tempFileDeletion => _t('tempFileDeletion');
  String get tempFileDeletionDesc => _t('tempFileDeletionDesc');
  String get noAction => _t('noAction');
  String get lockAgain => _t('lockAgain');
  String get goToHomeScreen => _t('goToHomeScreen');
  String get tempFileDeletionExit => _t('tempFileDeletionExit');

  // ── Advanced Settings ──
  String get intruderSelfie => _t('intruderSelfie');
  String get intruderSelfieDesc => _t('intruderSelfieDesc');
  String get breakInAlert => _t('breakInAlert');
  String get breakInAlertDesc => _t('breakInAlertDesc');
  String get wrongPasswordAlert => _t('wrongPasswordAlert');
  String get wrongPasswordAlertDesc => _t('wrongPasswordAlertDesc');
  String get fakeVault => _t('fakeVault');
  String get fakeVaultDesc => _t('fakeVaultDesc');
  String get changeFakeVaultPin => _t('changeFakeVaultPin');
  String fakeVaultPinCurrent(String pin) => '${_t('current')}: $pin';
  String get setFakeVaultPin => _t('setFakeVaultPin');
  String get fakeVaultPinDesc => _t('fakeVaultPinDesc');
  String get fakeVaultPin => _t('fakeVaultPin');
  String get pinMinDigits => _t('pinMinDigits');
  String get fakePinMustDiffer => _t('fakePinMustDiffer');
  String get flipToClose => _t('flipToClose');
  String get flipToCloseDesc => _t('flipToCloseDesc');
  String get attempts => _t('attempts');

  // ── Private Camera ──
  String get privateCameraDesc => _t('privateCameraDesc');
  String get takePhoto => _t('takePhoto');
  String get recordVideo => _t('recordVideo');
  String get photoQuality => _t('photoQuality');
  String get saveLocation => _t('saveLocation');
  String get setDefaultQuality => _t('setDefaultQuality');
  String get chooseSaveFolder => _t('chooseSaveFolder');
  String get low => _t('low');
  String get medium => _t('medium');
  String get high => _t('high');
  String get maximum => _t('maximum');
  String capturedAndSaved(String folder) =>
      '${_t('capturedSavedTo')} ($folder)';
  String get failedToSaveCapture => _t('failedToSaveCapture');

  // ── Disguise Icon ──
  String get changeCalculatorIcon => _t('changeCalculatorIcon');
  String get chooseCalculatorIcon => _t('chooseCalculatorIcon');
  String get pressEqualsToUnlock => _t('pressEqualsToUnlock');
  String get equalsUnlockDesc => _t('equalsUnlockDesc');
  String get fingerprintUnlock => _t('fingerprintUnlock');
  String get fingerprintUnlockDesc => _t('fingerprintUnlockDesc');
  String get shortPress => _t('shortPress');
  String get longPress => _t('longPress');
  String get fingerprintEnabled => _t('fingerprintEnabled');

  // ── Lock Type ──
  String get changeUnlockPin => _t('changeUnlockPin');
  String get currentPin => _t('currentPin');
  String get newPin => _t('newPin');
  String get confirmNewPin => _t('confirmNewPin');
  String get currentPinIncorrect => _t('currentPinIncorrect');
  String get pinsDoNotMatch => _t('pinsDoNotMatch');
  String get pinChangedSuccessfully => _t('pinChangedSuccessfully');
  String get pin => _t('pin');
  String get password => _t('password');

  // ── Recovery Question ──
  String get question => _t('question');
  String get answer => _t('answer');
  String get recoveryQuestionDesc => _t('recoveryQuestionDesc');
  String get recoveryQuestionSaved => _t('recoveryQuestionSaved');
  String get whereIsBirthplace => _t('whereIsBirthplace');
  String get whatIsPetName => _t('whatIsPetName');
  String get whatIsMotherMaidenName => _t('whatIsMotherMaidenName');
  String get whatWasFirstSchool => _t('whatWasFirstSchool');
  String get whatIsFavoriteMovie => _t('whatIsFavoriteMovie');
  String get whatCityBornIn => _t('whatCityBornIn');

  // ── Backup ──
  String get backUpNow => _t('backUpNow');
  String get restoreTheBackup => _t('restoreTheBackup');
  String get restoreBackup => _t('restoreBackup');
  String get backupPathDesc => _t('backupPathDesc');
  String get restorePathDesc => _t('restorePathDesc');
  String get restoreWarning => _t('restoreWarning');
  String get backupCompleted => _t('backupCompleted');
  String get noBackupFound => _t('noBackupFound');
  String get backupRestoredRestart => _t('backupRestoredRestart');

  // ── Retrieve Files ──
  String get automaticRetrieval => _t('automaticRetrieval');
  String get manualRetrieval => _t('manualRetrieval');
  String get preventingLostFilesHelp => _t('preventingLostFilesHelp');
  String get scanningVaultDir => _t('scanningVaultDir');
  String get retrieveDesc => _t('retrieveDesc');
  String get manualRecoveryInstructions => _t('manualRecoveryInstructions');
  String get tipsToAvoidLoss => _t('tipsToAvoidLoss');
  String get noLostFilesFound => _t('noLostFilesFound');
  String filesRecovered(int count) => '$count ${_t('filesUnit')} ${_t('recoveredToFiles')}';

  // ── Device Migration ──
  String get iAmOldDevice => _t('iAmOldDevice');
  String get iAmNewDevice => _t('iAmNewDevice');
  String get migrationImported => _t('migrationImported');
  String get noMigrationFileFound => _t('noMigrationFileFound');

  // ── About ──
  String get rateUs => _t('rateUs');
  String get privacyPolicy => _t('privacyPolicy');
  String get termsOfService => _t('termsOfService');
  String get developedBy => _t('developedBy');

  // ── Dialogs ──
  String get rememberMyChoice => _t('rememberMyChoice');
  String get tips => _t('tips');
  String get chooseOneFolder => _t('chooseOneFolder');
  String get newFolder => _t('newFolder');
  String get scanComplete => _t('scanComplete');
  String get scanningOldVersion => _t('scanningOldVersion');
  String cacheClearMsg(String size) =>
      '${_t('cacheClearMsg').replaceAll('{size}', size)}';
  String get cacheCleared => _t('cacheCleared');
  String get memoryCleared => _t('memoryCleared');
  String get clearMemoryDesc => _t('clearMemoryDesc');

  // ── FAB Menu ──
  String get captureVideo => _t('captureVideo');
  String get allFiles => _t('allFiles');
  String get audios => _t('audios');

  // ── Misc ──
  String get of_ => _t('of');
  String get restoredToDownloads => _t('restoredToDownloads');
  String get recoveredToFiles => _t('recoveredToFiles');
  String get filesUnit => _t('filesUnit');
  String get encrypting => _t('encrypting');
  String get current => _t('current');
  String get changeTo => _t('changeTo');
  String get capturedSavedTo => _t('capturedSavedTo');
  String folderCreated(String name) => '${_t('folderCreatedMsg').replaceAll('{name}', name)}';

  // ── Subfolder ──
  String get createSubfolder => _t('createSubfolder');
  String get subfolderName => _t('subfolderName');
  String get subfolderAlreadyExists => _t('subfolderAlreadyExists');
  String subfolderCreated(String name) => _t('subfolderCreatedMsg').replaceAll('{name}', name);
  String get deleteSubfolder => _t('deleteSubfolder');
  String deleteSubfolderWithFiles(String folder, int count) =>
      _t('deleteSubfolderWithFiles').replaceAll('{folder}', folder).replaceAll('{count}', '$count');
  String deleteEmptySubfolderQ(String folder) =>
      _t('deleteEmptySubfolderQ').replaceAll('{folder}', folder);
  String subfolderDeletedMsg(String folder) =>
      _t('subfolderDeletedMsg').replaceAll('{folder}', folder);
  String subfolderDeletedWithFilesMsg(String folder, int count) =>
      _t('subfolderDeletedWithFilesMsg').replaceAll('{folder}', folder).replaceAll('{count}', '$count');
  String subfoldersCount(int count) => _t('subfoldersCount').replaceAll('{count}', '$count');

  // ── Setup Screen ──
  String get calculatorVault => _t('calculatorVault');
  String get storagePermissionMsg => _t('storagePermissionMsg');
  String get grant => _t('grant');
  String get welcome => _t('welcome');
  String get setupPasswordDesc => _t('setupPasswordDesc');
  String get next => _t('next');
  String get recoveryQuestionTitle => _t('recoveryQuestionTitle');
  String get securityQuestionChooseDesc => _t('securityQuestionChooseDesc');
  String get yourAnswer => _t('yourAnswer');
  String get typeYourAnswer => _t('typeYourAnswer');
  String get securityQuestionHelpText => _t('securityQuestionHelpText');
  String get pleaseEnterAnswer => _t('pleaseEnterAnswer');
  String get confirm => _t('confirm');
  String get pleaseEnterRecoveryAnswer => _t('pleaseEnterRecoveryAnswer');
  String get passwordSetupSuccessInfo => _t('passwordSetupSuccessInfo');
  String get somePermissionsNotGranted => _t('somePermissionsNotGranted');
  String get pleaseGrantPermission => _t('pleaseGrantPermission');

  // ── Calculator Setup Dialogs ──
  String get passwordOnlyNumbers => _t('passwordOnlyNumbers');
  String get setPassword => _t('setPassword');
  String get setPasswordDesc => _t('setPasswordDesc');
  String get confirmPasswordTitle => _t('confirmPasswordTitle');
  String get confirmPasswordDesc => _t('confirmPasswordDesc');
  String get mismatchTitle => _t('mismatchTitle');
  String get passwordMismatchDesc => _t('passwordMismatchDesc');
  String get invalidPasswordTitle => _t('invalidPasswordTitle');
  String get passwordLengthError => _t('passwordLengthError');
  String tooManyWrongAttempts(int max) =>
      _t('tooManyWrongAttempts').replaceAll('{max}', '$max');
  String get authenticateToUnlock => _t('authenticateToUnlock');

  // ── Media Viewer ──
  String get sharingFile => _t('sharingFile');
  String get fileUnhiddenRestored => _t('fileUnhiddenRestored');
  String movedToFolder(String folder) =>
      '${_t('movedTo')} $folder';
  String get noFiles => _t('noFiles');
  String get unhide => _t('unhide');
  String get restoreFileToDevice => _t('restoreFileToDevice');
  String get move => _t('move');
  String get moveToAnotherFolder => _t('moveToAnotherFolder');
  String get filesAlreadyInFolder => _t('filesAlreadyInFolder');
  String get openWith => _t('openWith');
  String get openUsingAnotherApp => _t('openUsingAnotherApp');
  String get openingExternalApp => _t('openingExternalApp');
  String moveToRecycleBinFile(String name) =>
      '${_t('moveToRecycleBinFileQ').replaceAll('{name}', name)}';

  // ── Note Editor ──
  String get titleCannotBeEmpty => _t('titleCannotBeEmpty');
  String get deleteNote => _t('deleteNote');
  String get noteToRecycleBin => _t('noteToRecycleBin');
  String get discardChanges => _t('discardChanges');
  String get unsavedChangesMsg => _t('unsavedChangesMsg');
  String get keepEditing => _t('keepEditing');
  String get discard => _t('discard');
  String get editNote => _t('editNote');
  String get newNote => _t('newNote');
  String get titleHint => _t('titleHint');
  String get startWriting => _t('startWriting');

  // ── Vault view modes ──
  String get listView => _t('listView');
  String get gridView => _t('gridView');
  String get staggeredGridView => _t('staggeredGridView');
  String get sort => _t('sort');
  String get noFoldersInVault => _t('noFoldersInVault');
  String deleteFolderWithFiles(String folder, int count) =>
      _t('deleteFolderWithFiles').replaceAll('{folder}', folder).replaceAll('{count}', '$count');
  String deleteEmptyFolderQ(String folder) =>
      _t('deleteEmptyFolderQ').replaceAll('{folder}', folder);
  String folderDeletedMsg(String folder) =>
      _t('folderDeletedMsg').replaceAll('{folder}', folder);
  String folderDeletedWithFilesMsg(String folder, int count) =>
      _t('folderDeletedWithFilesMsg').replaceAll('{folder}', folder).replaceAll('{count}', '$count');
  String sharingFiles(int count) =>
      _t('sharingFiles').replaceAll('{count}', '$count');

  // ── Dialogs ──
  String orphanedFilesFound(int count) =>
      _t('orphanedFilesFound').replaceAll('{count}', '$count');
  String get noOldVersionData => _t('noOldVersionData');
  String get emptyBinWarning => _t('emptyBinWarning');

  // ── Advanced Settings ──
  String get viewIntruderSelfies => _t('viewIntruderSelfies');
  String get viewIntruderSelfiesDesc => _t('viewIntruderSelfiesDesc');

  // ── Disguise Icon extras ──
  String get chooseCalcStyle => _t('chooseCalcStyle');

  // ── Launcher Icon ──
  String get changeAppIcon => _t('changeAppIcon');
  String get chooseAppIcon => _t('chooseAppIcon');
  String get appIconChanged => _t('appIconChanged');
  String get appIconDefault => _t('appIconDefault');
  String get restartToApply => _t('restartToApply');

  // ── Break-in Alert Dialog ──
  String failedUnlockAttempts(int count) =>
      _t('failedUnlockAttempts').replaceAll('{count}', '$count');
  String get lastAttempt => _t('lastAttempt');

  // ── Dark/Light Mode ──
  String get darkMode => _t('darkMode');
  String get lightMode => _t('lightMode');

  // ── Browser Info Dialog ──
  String get veryImportant => _t('veryImportant');
  String get infoRecoveryCode => _t('infoRecoveryCode');
  String get infoReinstall => _t('infoReinstall');
  String get infoStoragePath => _t('infoStoragePath');
  String get infoFilesOnDevice => _t('infoFilesOnDevice');
  String get infoBackupData => _t('infoBackupData');
  String get infoDoNotClean => _t('infoDoNotClean');
  String get gotIt => _t('gotIt');

  // ── Recovery Code Dialog ──
  String get passwordRecovery => _t('passwordRecovery');
  String get enterAnswerToRecover => _t('enterAnswerToRecover');
  String get incorrectAnswer => _t('incorrectAnswer');
  String get vaultUnlocked => _t('vaultUnlocked');
  String get noRecoveryQuestionSet => _t('noRecoveryQuestionSet');
  String get enterNewPasswordDesc => _t('enterNewPasswordDesc');
  String get confirmNewPasswordDesc => _t('confirmNewPasswordDesc');
  String get passwordResetSuccess => _t('passwordResetSuccess');

  // ── Backup Screen ──
  String backupFailed(String error) => _t('backupFailed').replaceAll('{error}', error);
  String restoreFailed(String error) => _t('restoreFailed').replaceAll('{error}', error);

  // ── Device Migration Screen ──
  String get migrationDescWifi => _t('migrationDescWifi');
  String get migrationDescUsb => _t('migrationDescUsb');
  String exportFailed(String error) => _t('exportFailed').replaceAll('{error}', error);
  String importFailed(String error) => _t('importFailed').replaceAll('{error}', error);
  String get importInstructions => _t('importInstructions');
  String noMigrationFileInstructions(String method) =>
      _t('noMigrationFileInstructions').replaceAll('{method}', method);
  String get wifiSharing => _t('wifiSharing');
  String get usbBluetoothEmail => _t('usbBluetoothEmail');

  // ── Media Viewer Info ──
  String get info => _t('info');
  String get fileInformation => _t('fileInformation');
  String get fileName => _t('fileName');
  String get fileSize => _t('fileSize');
  String get addedTime => _t('addedTime');
  String get createdTime => _t('createdTime');
  String get filePath => _t('filePath');
  String get originalPath => _t('originalPath');
  String get encryptionMode => _t('encryptionMode');
  String get imageSize => _t('imageSize');

  // ── Intruder Selfie Screen ──
  String get intruderSelfies => _t('intruderSelfies');
  String get deleteAllSelfies => _t('deleteAllSelfies');
  String get deleteAllSelfiesConfirm => _t('deleteAllSelfiesConfirm');
  String get noIntruderSelfies => _t('noIntruderSelfies');
  String get intruderSelfieEmptyDesc => _t('intruderSelfieEmptyDesc');
  String get intruderSelfieTitle => _t('intruderSelfieTitle');

  // ── Recovery Question Screen ──
  String get passwordRecoveryQuestionTitle => _t('passwordRecoveryQuestionTitle');

  // ── Retrieve Files Screen ──
  String get noVaultDataFound => _t('noVaultDataFound');
  String get noLostFilesFoundDesc => _t('noLostFilesFoundDesc');
  String foundLostFiles(int count) => _t('foundLostFiles').replaceAll('{count}', '$count');
  String foundLostFilesDesc(int count) => _t('foundLostFilesDesc').replaceAll('{count}', '$count');
  String get recover => _t('recover');
  String filesRecoveredToFolder(int count) => _t('filesRecoveredToFolder').replaceAll('{count}', '$count');
  String scanError(String error) => _t('scanError').replaceAll('{error}', error);
  String get manualRetrievalInstructions => _t('manualRetrievalInstructions');
  String get manualRetrievalSubtitle => _t('manualRetrievalSubtitle');
  String get preventingLostFilesTitle => _t('preventingLostFilesTitle');
  String get preventingLostFilesInstructions => _t('preventingLostFilesInstructions');
  String get preventingLostFilesSubtitle => _t('preventingLostFilesSubtitle');
  String get automaticRetrievalSubtitle => _t('automaticRetrievalSubtitle');

  // ── Private Camera Screen ──
  String cameraError(String error) => _t('cameraError').replaceAll('{error}', error);
  String get takePhotoSubtitle => _t('takePhotoSubtitle');
  String get recordVideoSubtitle => _t('recordVideoSubtitle');

  // ── File Browser Filter Labels ──
  String get filterAll => _t('filterAll');
  String get filterImages => _t('filterImages');
  String get filterVideos => _t('filterVideos');
  String get filterAudio => _t('filterAudio');
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => [
        'en', 'zh', 'vi', 'ja', 'es', 'ar', 'ru',
        'pt', 'fr', 'ko', 'de', 'it', 'th', 'hi',
      ].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async =>
      AppLocalizations(locale);

  @override
  bool shouldReload(covariant LocalizationsDelegate old) => false;
}

// ═══════════════════════════════════════════════════════════════════════════
// TRANSLATIONS
// ═══════════════════════════════════════════════════════════════════════════
const Map<String, Map<String, String>> _translations = {
  'en': _en,
  'vi': _vi,
  'ko': _ko,
  'ja': _ja,
  'zh': _zhCN,
  'zh_CN': _zhCN,
  'zh_TW': _zhTW,
  'es': _es,
  'ar': _ar,
  'ru': _ru,
  'pt': _pt,
  'fr': _fr,
  'de': _de,
  'it': _it,
  'th': _th,
  'hi': _hi,
};

// ── English ──────────────────────────────────────────────────────────────
const _en = <String, String>{
  // Nav
  'vault': 'Vault',
  'notes': 'Notes',
  'recycleBin': 'Recycle Bin',
  'settings': 'Settings',
  'about': 'About',
  'yourSecretsGuarded': 'Your secrets, guarded.',

  // Settings main
  'general': 'General',
  'safe': 'Safe',
  'disguiseIcon': 'Disguise Icon',
  'privateCamera': 'Private Camera',
  'advanced': 'Advanced',
  'manageSubscriptions': 'Manage Subscriptions',
  'retrieveLostFiles': 'Retrieve Lost Files',
  'restoreOldVersionData': 'Restore old version data',
  'backUp': 'Back up',
  'deviceMigration': 'Device Migration',
  'deviceMigrationWifi': 'Device Migration (WIFI)',
  'changeLanguage': 'Change Language',
  'share': 'Share',
  'clearCache': 'Clear Cache',
  'clearMemory': 'Clear Memory',

  // Actions
  'cancel': 'CANCEL',
  'delete': 'DELETE',
  'remove': 'REMOVE',
  'restore': 'Restore',
  'save': 'SAVE',
  'create': 'CREATE',
  'change': 'CHANGE',
  'clear': 'CLEAR',
  'apply': 'APPLY',
  'ok': 'OK',
  'undo': 'UNDO',
  'edit': 'Edit',
  'selectAll': 'Select All',
  'back': 'Back',
  'menu': 'Menu',

  // Vault
  'pictures': 'Pictures',
  'videos': 'Videos',
  'files': 'Files',
  'createNewFolder': 'Create New Folder',
  'folderName': 'Folder name',
  'folderAlreadyExists': 'Folder already exists',
  'deleteFolder': 'Delete Folder?',
  'storageUsage': '0.4 GB / 10 GB',

  // Vault folder
  'hide': 'Hide',
  'encrypt': 'Encrypt',
  'encrypted': 'Encrypted',
  'hidden': 'Hidden',
  'selected': 'selected',
  'removeFiles': 'Remove files?',
  'movedToRecycleBin': 'Moved to Recycle Bin',
  'restoreToDevice': 'Restore to Device',
  'noFilesIn': 'No files in {folder}',
  'tapToPickFiles': 'Tap + to pick files and hide or encrypt them',
  'filesUnit': 'file(s)',
  'of': 'of',
  'restoredToDownloads': 'restored to Downloads',
  'moveToRecycleBinQ': 'Move {count} file(s) to Recycle Bin?',

  // File browser
  'selectFiles': 'Select Files',
  'moveToVault': 'Move to Vault',
  'noFilesFound': 'No files found',
  'noMediaFiles': 'No media files on your device',
  'all': 'All',
  'images': 'Images',
  'audio': 'Audio',
  'document': 'Document',
  'encrypting': 'Encrypting',
  'filesWillBeRemoved': 'Files will be removed from your device',

  // File viewer
  'deleteFile': 'Delete File',
  'decryptionFailed': 'Decryption Failed',
  'unknownError': 'An unknown error occurred.',
  'videoPreviewUnavailable': 'Video Preview Unavailable',
  'videoPreviewMsg': 'Video playback is disabled in secure mode.\nDecrypting to a temp file would expose the content.',
  'audioUnavailable': 'Audio Playback Unavailable',
  'audioUnavailableMsg': 'Audio playback is disabled in secure mode.\nDecrypting to a temp file would expose the content.',
  'docPreviewUnavailable': 'Document Preview Unavailable',
  'docPreviewMsg': 'Document rendering is not available in secure mode.\nThe file remains safely encrypted in your vault.',
  'archiveHidden': 'Archive Contents Hidden',
  'archiveHiddenMsg': 'Archive contents cannot be previewed.',
  'previewNotAvailable': 'Preview Not Available',
  'previewNotAvailableMsg': 'This file type cannot be previewed.',
  'cannotRenderImage': 'Cannot Render Image',
  'cannotRenderImageMsg': 'The file may be corrupted or in an unsupported format.',
  'fileRestoredToDownloads': 'File restored to Downloads',
  'failedToRestoreFile': 'Failed to restore file',
  'changeTo': 'Change to',
  'modeChangedTo': 'Mode changed to',

  // Calculator
  'calculator': 'Calculator',
  'history': 'History',
  'passwordRecoveryTriggered': 'Password recovery triggered.',

  // Notes
  'searchNotes': 'Search notes...',
  'noNotesYet': 'No notes yet',
  'tapToCreateNote': 'Tap + to create your first note',
  'noMatchingNotes': 'No matching notes',
  'tryDifferentSearch': 'Try a different search term',
  'justNow': 'Just now',
  'minuteAgo': 'minute ago',
  'minutesAgo': 'minutes ago',
  'hourAgo': 'hour ago',
  'hoursAgo': 'hours ago',
  'dayAgo': 'day ago',
  'daysAgo': 'days ago',
  'monthAgo': 'month ago',
  'monthsAgo': 'months ago',
  'yearAgo': 'year ago',
  'yearsAgo': 'years ago',

  // Browser

  // Recycle bin
  'recycleBinEmpty': 'Recycle Bin is empty',
  'deletedFilesAppearHere': 'Deleted files and notes will appear here',
  'emptyRecycleBin': 'Empty Recycle Bin?',
  'deleteAll': 'Delete All',
  'autoDeleteWarning': 'Files will be automatically deleted after 60 days.',
  'permanentlyDeleted': 'Permanently deleted',
  'noteRestored': 'Note restored',
  'recycleBinEmptied': 'Recycle bin emptied',
  'fileRestoredTo': 'File restored to',
  'advertisement': 'ADVERTISEMENT',

  // Permission
  'secureAccessRequired': 'Secure Access Required',
  'permissionDesc': 'To securely store and protect your private files, this app needs access to your device storage, camera, and photo/media library.',
  'storageAccess': 'Storage Access',
  'storageAccessDesc': 'Read & write files to secure vault',
  'cameraAccess': 'Camera Access',
  'cameraAccessDesc': 'Take photos directly into the vault',
  'mediaAccess': 'Media Access',
  'mediaAccessDesc': 'Import photos, videos & audio files',
  'grantPermissions': 'Grant Permissions',
  'permissionsRequired': 'Permissions are required to use this app.',
  'permissionRequired': 'Permission Required',
  'openSettings': 'OPEN SETTINGS',
  'allPermissionsRequired': 'All permissions must be granted to use this app. Please try again.',
  'enableInDeviceSettings': 'Storage, camera, and photo/media permissions are required to use this app. Please enable them in your device settings.',

  // General settings
  'themeManager': 'Theme Manager',
  'themeManagerPremium': 'Theme Manager (Premium)',
  'recycleBinSetting': 'Recycle Bin',
  'recycleBinDesc': 'After a file is deleted, it moves to the Recycle Bin automatically',
  'showHighestQuality': 'Show images at the highest quality',
  'slideshowInterval': 'Slideshow Interval',
  'sec': 'sec',
  'slideshowTransition': 'Slideshow Transition',
  'slideshowRandomPlay': 'Slideshow Random Play',
  'shakeClose': 'Shake Close',
  'shakeClosePremium': 'Shake Close (Premium)',
  'shakeCloseDesc': 'Shake the phone go to home screen',
  'playVideoMode': 'Play Video Mode',
  'playVideoModeDesc': "Use the app's built-in video player to open the video and play it",
  'selectEncryptionMode': 'Select an Encryption Mode',
  'encryptionModeDesc': 'Encryption: Encrypts all bits of a file and is suitable for small, high-security files.',
  'hiddenModeDesc': 'Hidden: Handles only file names and is suitable for large, low-security files.',
  'folderRecommendation': '(We do not recommend that you put too many files in one folder. For more than 1000 files, we recommend that you put them in a different folder.)',
  'premiumRequiredMsg': '{feature} requires Premium. Go to Settings > Manage Subscriptions to activate.',
  'themeSetRestart': 'Theme set to {theme}. Restart app to apply.',
  'natural': 'Natural',
  'fade': 'Fade',
  'slide': 'Slide',
  'zoom': 'Zoom',
  'alwaysAsk': 'Always Ask',
  'encryption': 'Encryption',

  // Safe settings
  'lockType': 'Lock Type',
  'passwordRecoveryQuestion': 'Password Recovery Question',
  'screenOffAction': 'Screen Off Action',
  'screenOffActionDesc': 'The status of the app after screen is locked',
  'tempFileDeletion': 'Temporary File Deletion Time',
  'tempFileDeletionDesc': 'Delete the decrypted temporary file, after the app is locked',
  'noAction': 'No Action',
  'lockAgain': 'Lock Again',
  'goToHomeScreen': 'Go to Home Screen',
  'tempFileDeletionExit': 'Delete the decrypted temporary file, after exiting the app',

  // Advanced settings
  'intruderSelfie': 'Intruder Selfie',
  'intruderSelfieDesc': 'Automatically capture a photo when someone enters the wrong password',
  'breakInAlert': 'Break-in Alert',
  'breakInAlertDesc': 'Send a notification when wrong password is entered multiple times',
  'wrongPasswordAlert': 'Wrong Password Alert',
  'wrongPasswordAlertDesc': 'Maximum wrong PIN attempts before triggering alert',
  'fakeVault': 'Fake Vault',
  'fakeVaultDesc': 'Create a decoy vault accessible with a different PIN. Show fake content to intruders',
  'changeFakeVaultPin': 'Change Fake Vault PIN',
  'current': 'Current',
  'setFakeVaultPin': 'Set Fake Vault PIN',
  'fakeVaultPinDesc': 'Enter a different PIN from your main vault PIN. When this PIN is entered, a fake vault with decoy content will be shown.',
  'fakeVaultPin': 'Fake Vault PIN',
  'pinMinDigits': 'PIN must be at least 4 digits',
  'fakePinMustDiffer': 'Fake PIN must be different from your main PIN',
  'flipToClose': 'Flip to Close',
  'flipToCloseDesc': 'When the phone is flipped face-down, the app closes and returns to home screen',
  'attempts': 'attempts',

  // Private camera
  'privateCameraDesc': 'Photos and videos captured here are saved directly into the vault. They never appear in your gallery.',
  'takePhoto': 'Take Photo',
  'recordVideo': 'Record Video',
  'photoQuality': 'Photo Quality',
  'saveLocation': 'Save Location',
  'setDefaultQuality': 'Set default capture quality',
  'chooseSaveFolder': 'Choose which vault folder to save captures',
  'low': 'Low',
  'medium': 'Medium',
  'high': 'High',
  'maximum': 'Maximum',
  'capturedSavedTo': 'Captured and saved to vault',
  'failedToSaveCapture': 'Failed to save capture',

  // Disguise icon
  'changeCalculatorIcon': 'Change Calculator Theme',
  'chooseCalculatorIcon': 'Choose the Calculator theme',
  'pressEqualsToUnlock': 'Press the "=" button to unlock',
  'equalsUnlockDesc': 'If you\'ve selected using a PIN to unlock, you can enter your PIN into the calculator to unlock. You can require pressing the "=" after entering the PIN.',
  'fingerprintUnlock': 'Fingerprint Unlock',
  'fingerprintUnlockPremium': 'Fingerprint Unlock (Premium)',
  'fingerprintUnlockDesc': 'Use your fingerprint to enter the vault from Calculator',
  'shortPress': 'Short Press',
  'longPress': 'Long Press',
  'fingerprintEnabled': 'Fingerprint unlock enabled. You can now use your fingerprint on the calculator screen.',

  // Lock type
  'changeUnlockPin': 'Change Unlock PIN',
  'currentPin': 'Current PIN',
  'newPin': 'New PIN',
  'confirmNewPin': 'Confirm New PIN',
  'currentPinIncorrect': 'Current PIN is incorrect',
  'pinsDoNotMatch': 'PINs do not match',
  'pinChangedSuccessfully': 'PIN changed successfully',
  'pin': 'PIN',
  'password': 'Password',

  // Recovery question
  'question': 'Question: ',
  'answer': 'Answer: ',
  'recoveryQuestionDesc': 'The security question lets you reset your password if you forget it in the future. Please choose a question that you can easily remember. Once you forget the answer to the question, your encrypted data may be lost.',
  'recoveryQuestionSaved': 'Recovery question saved',
  'whereIsBirthplace': "Where's my birthplace?",
  'whatIsPetName': "What is my pet's name?",
  'whatIsMotherMaidenName': "What is my mother's maiden name?",
  'whatWasFirstSchool': 'What was my first school?',
  'whatIsFavoriteMovie': 'What is my favorite movie?',
  'whatCityBornIn': 'What city was I born in?',


  // Manage subscriptions
  'activatePremium': 'Activate Premium',
  'activatePremiumQ': 'Activate premium features?',
  'premiumUnlockList': 'This will unlock:\n- Theme Manager\n- Shake Close\n- Fingerprint Unlock\n- Ad-free experience',
  'premiumActive': 'Premium Active',
  'upgradeToPremium': 'Upgrade to Premium',
  'premiumActiveDesc': 'You have access to all premium features.',
  'premiumUpgradeDesc': 'Unlock all features including Theme Manager, Shake Close, Fingerprint Unlock, and more.',
  'adFreeExperience': 'Ad-free experience',
  'subscribeNow': 'Subscribe Now',
  'restorePurchases': 'Restore Purchases',
  'restoringPurchases': 'Restoring purchases...',
  'cancelPremium': 'CANCEL PREMIUM',
  'cancelPremiumQ': 'Cancel Premium?',
  'premiumWillBeDisabled': 'Premium features will be disabled.',
  'keep': 'KEEP',
  'premiumActivated': 'Premium activated successfully!',
  'premiumStatusActive': 'Premium status is active',
  'noPurchasesFound': 'No previous purchases found',

  // Backup
  'backUpNow': 'Back Up Now',
  'restoreTheBackup': 'Restore the Backup',
  'restoreBackup': 'Restore Backup',
  'backupPathDesc': 'Save a snapshot of your vault database and settings. Your files are already stored safely in .calcsafe_not_delete/ and survive app uninstall.',
  'restorePathDesc': 'Restore your vault database and settings from a previous backup snapshot.',
  'restoreWarning': 'This will replace your current vault data with the backup. Any files added since the last backup may be lost.\n\nAre you sure you want to continue?',
  'backupCompleted': 'Backup completed successfully',
  'noBackupFound': 'No backup file found',
  'backupRestoredRestart': 'Backup restored successfully. Please restart the app.',

  // Retrieve files
  'automaticRetrieval': 'Automatic Retrieval',
  'manualRetrieval': 'Manual Retrieval',
  'preventingLostFilesHelp': 'Preventing Lost Files Help',
  'scanningVaultDir': 'Scanning vault directory...',
  'retrieveDesc': 'Scan the vault directory for orphaned encrypted files and recover them.\nRecovery path: PrivacySafe/LostFileRestore folder in your internal storage.',
  'manualRecoveryInstructions': 'Instructions for manually recovering vault files',
  'tipsToAvoidLoss': 'Tips to avoid losing your vault files',
  'noLostFilesFound': 'No lost files found. All encrypted files in the vault are properly tracked.',
  'recoveredToFiles': 'recovered to Files folder',

  // Device migration
  'iAmOldDevice': 'I AM OLD DEVICE',
  'iAmNewDevice': 'I AM NEW DEVICE',
  'migrationImported': 'Migration imported successfully! Please restart the app.',
  'noMigrationFileFound': 'No migration file found.',

  // About
  'rateUs': 'Rate Us',
  'privacyPolicy': 'Privacy Policy',
  'termsOfService': 'Terms of Service',
  'developedBy': 'Developed by  ',

  // Dialogs
  'rememberMyChoice': 'Remember my choice',
  'tips': 'TIPS',
  'chooseOneFolder': 'Please choose one folder',
  'newFolder': 'New Folder',
  'scanComplete': 'Scan Complete',
  'scanningOldVersion': 'Scanning for old version data...',
  'cacheClearMsg': 'Clear {size} of cached data? This will not delete your vault files.',
  'cacheCleared': 'Cache cleared successfully',
  'memoryCleared': 'Memory cleared successfully',
  'clearMemoryDesc': 'Clear temporary decrypted files from memory? Your vault files will not be affected.',

  // FAB
  'captureVideo': 'Capture Video',
  'allFiles': 'All Files',
  'audios': 'Audios',

  // Misc
  'folderCreatedMsg': 'Folder "{name}" created',

  // Subfolder
  'createSubfolder': 'Create Subfolder',
  'subfolderName': 'Subfolder name',
  'subfolderAlreadyExists': 'Subfolder already exists',
  'subfolderCreatedMsg': 'Subfolder "{name}" created',
  'deleteSubfolder': 'Delete Subfolder?',
  'deleteSubfolderWithFiles': 'Delete "{folder}" and move {count} file(s) to Recycle Bin?',
  'deleteEmptySubfolderQ': 'Delete empty subfolder "{folder}"?',
  'subfolderDeletedMsg': 'Subfolder "{folder}" deleted',
  'subfolderDeletedWithFilesMsg': 'Subfolder "{folder}" deleted, {count} file(s) moved to Recycle Bin',
  'subfoldersCount': '{count} subfolder(s)',

  // Setup screen
  'calculatorVault': 'CalcSafe',
  'storagePermissionMsg': 'This app requires storage, camera, and photo/media permissions to function properly.',
  'grant': 'Grant',
  'welcome': 'Welcome!',
  'setupPasswordDesc': 'Please set up your password protection.\nTap Next to continue.',
  'next': 'Next',
  'recoveryQuestionTitle': 'Recovery Question',
  'securityQuestionChooseDesc': 'Choose a security question so you can recover your password if you forget it.',
  'yourAnswer': 'Your Answer',
  'typeYourAnswer': 'Type your answer',
  'securityQuestionHelpText': 'The security question lets you reset your password if you forget it. Please choose a question that you can easily remember.',
  'pleaseEnterAnswer': 'Please enter an answer.',
  'confirm': 'Confirm',
  'pleaseEnterRecoveryAnswer': 'Please enter an answer to the recovery question.',
  'passwordSetupSuccessInfo': 'In case you forget your password you can retrieve it by entering "11223344" into Calculator and press the "=" button. Then retrieve your password by entering the answer of your security question.',
  'somePermissionsNotGranted': 'Some permissions were not granted. Please try again.',
  'pleaseGrantPermission': 'Please grant permission to use the app.',

  // Calculator setup dialogs
  'passwordOnlyNumbers': 'Password can only contain numbers',
  'setPassword': 'Set Password',
  'setPasswordDesc': 'Please set a 4–8 digit password into the calculator and press "=" to confirm.',
  'confirmPasswordTitle': 'Confirm Password',
  'confirmPasswordDesc': 'Please re-enter your password and press "=" to confirm.',
  'mismatchTitle': 'Mismatch',
  'passwordMismatchDesc': 'Passwords do not match. Please re-enter your password.',
  'invalidPasswordTitle': 'Invalid Password',
  'passwordLengthError': 'Password must be 4–8 digits.',
  'tooManyWrongAttempts': 'Too many wrong attempts ({max}). Selfie captured.',
  'authenticateToUnlock': 'Authenticate to unlock vault',

  // Media viewer
  'sharingFile': 'Sharing file...',
  'fileUnhiddenRestored': 'File unhidden and restored to device',
  'movedTo': 'Moved to',
  'noFiles': 'No files',
  'unhide': 'Unhide',
  'restoreFileToDevice': 'Restore file to device',
  'move': 'Move',
  'moveToAnotherFolder': 'Move to another folder',
  'filesAlreadyInFolder': 'Files are already in this folder',
  'openWith': 'Open with',
  'openUsingAnotherApp': 'Open using another app',
  'openingExternalApp': 'Opening with external app...',
  'moveToRecycleBinFileQ': 'Move "{name}" to Recycle Bin?',

  // Note editor
  'titleCannotBeEmpty': 'Title cannot be empty',
  'deleteNote': 'Delete Note',
  'noteToRecycleBin': 'This note will be moved to the Recycle Bin.',
  'discardChanges': 'Discard changes?',
  'unsavedChangesMsg': 'You have unsaved changes. Are you sure you want to go back?',
  'keepEditing': 'Keep editing',
  'discard': 'Discard',
  'editNote': 'Edit Note',
  'newNote': 'New Note',
  'titleHint': 'Title',
  'startWriting': 'Start writing...',

  // Vault view modes
  'listView': 'List',
  'gridView': 'Grid',
  'staggeredGridView': 'Staggered Grid',
  'sort': 'Sort',
  'noFoldersInVault': 'No folders in vault',
  'deleteFolderWithFiles': 'Delete "{folder}" and move {count} file(s) to Recycle Bin?',
  'deleteEmptyFolderQ': 'Delete empty folder "{folder}"?',
  'folderDeletedMsg': 'Folder "{folder}" deleted',
  'folderDeletedWithFilesMsg': 'Folder "{folder}" deleted, {count} file(s) moved to Recycle Bin',
  'sharingFiles': 'Sharing {count} file(s)...',

  // Dialogs
  'orphanedFilesFound': 'Found {count} orphaned file(s) from a previous version. These files are already encrypted in the vault directory but not tracked. Use "Retrieve Lost Files" to recover them.',
  'noOldVersionData': 'No old version data found. All vault files are up to date.',
  'emptyBinWarning': 'All files and notes in the recycle bin will be permanently deleted. This action cannot be undone.',

  // Advanced settings extras
  'viewIntruderSelfies': 'View Intruder Selfies',
  'viewIntruderSelfiesDesc': 'See captured photos from wrong attempts',

  // Disguise icon extras
  'fingerprintPremiumRequired': 'Fingerprint Unlock requires Premium. Go to Settings > Manage Subscriptions to activate.',
  'chooseCalcStyle': 'Choose Calculator Style',

  // Launcher icon
  'changeAppIcon': 'Change App Icon',
  'chooseAppIcon': 'Choose how the app appears on your home screen',
  'appIconChanged': 'App icon changed. It may take a moment to update on your home screen.',
  'appIconDefault': 'Default',
  'restartToApply': 'Restart the app to apply the new icon.',

  // Break-in alert
  'failedUnlockAttempts': '{count} failed unlock attempt(s) were detected while you were away.',
  'lastAttempt': 'Last attempt',

  // Dark/Light mode
  'darkMode': 'Dark Mode',
  'lightMode': 'Light Mode',

  // Browser info dialog
  'veryImportant': 'Very Important',
  'infoRecoveryCode': '1. In case you forget your password you can retrieve it by entering "11223344" into Calculator and press the "=" button. Then retrieve your password by entering the answer of your security question.',
  'infoReinstall': '2. If you accidentally uninstall the CalcSafe app, you need to re-install it again. Then enter the same unlock PIN to continue viewing the previous encrypted data.',
  'infoStoragePath': '3. Your encrypted files are stored in the .calcsafe_not_delete folder on your device storage. This folder survives app uninstall. It may be hidden in some file managers — check your file manager settings to show hidden files. Please do not delete any files in that folder.',
  'infoFilesOnDevice': '4. Your files are stored only on your device, so please make sure to backup your files before factory reset or changing to a new device.',
  'infoBackupData': '5. Please backup your encrypted data regularly to avoid data loss caused by lost phone or encrypted files being deleted by clean tools.',
  'infoDoNotClean': '6. Do not clean any files in CalcSafe when using clean tools.',
  'gotIt': 'GOT IT',

  // Recovery code dialog
  'passwordRecovery': 'Password Recovery',
  'enterAnswerToRecover': 'Enter the answer to your security question to unlock the vault.',
  'incorrectAnswer': 'Incorrect answer. Please try again.',
  'vaultUnlocked': 'Vault unlocked successfully.',
  'noRecoveryQuestionSet': 'No recovery question has been set up. Please set one in Settings > Recovery Question.',
  'enterNewPasswordDesc': 'Enter a new 4–8 digit password.',
  'confirmNewPasswordDesc': 'Re-enter the new password to confirm.',
  'passwordResetSuccess': 'Password has been reset successfully.',

  // Backup screen
  'backupFailed': 'Backup failed: {error}',
  'restoreFailed': 'Restore failed: {error}',

  // Device migration screen
  'migrationDescWifi': 'Transfer vault files between devices using WiFi.\n\nBoth devices must be on the same WiFi network.',
  'migrationDescUsb': 'Transfer vault files between devices via file sharing.\n\nExport your vault as a migration file to transfer to a new device.',
  'exportFailed': 'Export failed: {error}',
  'importFailed': 'Import failed: {error}',
  'importInstructions': 'Import Instructions',
  'noMigrationFileInstructions': 'No migration file found.\n\nSteps to import:\n1. On the OLD device, tap "I AM OLD DEVICE" to export\n2. Transfer the file to this device via {method}\n3. Save the file to:\n   PrivacySafe/Migration/vault_migration.json\n4. Come back here and tap "I AM NEW DEVICE" again',
  'wifiSharing': 'WiFi sharing',
  'usbBluetoothEmail': 'USB/Bluetooth/Email',

  // Media viewer info
  'info': 'Info',
  'fileInformation': 'File Information',
  'fileName': 'File name',
  'fileSize': 'File size',
  'addedTime': 'Added time',
  'createdTime': 'Created time',
  'filePath': 'File path',
  'originalPath': 'Original path',
  'encryptionMode': 'Encryption mode',
  'imageSize': 'Image size',

  // Intruder selfie screen
  'intruderSelfies': 'Intruder Selfies',
  'deleteAllSelfies': 'Delete All Selfies',
  'deleteAllSelfiesConfirm': 'Are you sure you want to delete all intruder selfies?',
  'noIntruderSelfies': 'No Intruder Selfies',
  'intruderSelfieEmptyDesc': 'When someone enters the wrong password, a selfie will be captured and shown here.',
  'intruderSelfieTitle': 'Intruder Selfie',

  // Recovery question screen (hardcoded strings)
  'passwordRecoveryQuestionTitle': 'Password Recovery Question',

  // Retrieve files screen
  'noVaultDataFound': 'No vault data directory found',
  'noLostFilesFoundDesc': 'No lost files found. All encrypted files in the vault are properly tracked.',
  'foundLostFiles': 'Found {count} Lost File(s)',
  'foundLostFilesDesc': 'Found {count} encrypted file(s) not tracked by the vault.\n\nThese may be from a previous app version or a failed operation.\n\nWould you like to recover them to the Files folder?',
  'recover': 'RECOVER',
  'filesRecoveredToFolder': '{count} file(s) recovered to Files folder',
  'scanError': 'Scan error: {error}',
  'manualRetrievalInstructions': 'To manually retrieve files:\n\n1. Connect your device to a computer via USB\n2. Navigate to your device storage\n3. Find the .calcsafe_not_delete/.vault_data folder\n4. Copy the .enc files to:\n   PrivacySafe/LostFileRestore/\n5. Run Automatic Retrieval again\n\nNote: Files are encrypted and can only be decrypted by this app.',
  'manualRetrievalSubtitle': 'Instructions for manually recovering vault files',
  'preventingLostFilesTitle': 'Preventing Lost Files',
  'preventingLostFilesInstructions': 'To prevent losing files:\n\n1. Back up regularly\n   Go to Settings > Back up > Back Up Now\n\n2. Don\'t force close the app\n   While files are being encrypted\n\n3. Keep enough storage space\n   Low storage can cause encryption failures\n\n4. Don\'t clear app data\n   This will delete all vault records\n\n5. Use Device Migration\n   When switching phones, use the migration\n   tool instead of manual file transfer',
  'preventingLostFilesSubtitle': 'Tips to avoid losing your vault files',
  'automaticRetrievalSubtitle': 'Scan the vault directory for orphaned encrypted files and recover them.\nRecovery path: PrivacySafe/LostFileRestore folder in your internal storage.',

  // Private camera screen
  'cameraError': 'Camera error: {error}',
  'takePhotoSubtitle': 'Capture a photo directly into the vault',
  'recordVideoSubtitle': 'Record a video directly into the vault',

  // File browser filter labels
  'filterAll': 'All',
  'filterImages': 'Images',
  'filterVideos': 'Videos',
  'filterAudio': 'Audio',
};

// ── Vietnamese ───────────────────────────────────────────────────────────
const _vi = <String, String>{
  'vault': 'Kho lưu trữ',
  'notes': 'Ghi chú',
  'recycleBin': 'Thùng rác',
  'settings': 'Cài đặt',
  'about': 'Giới thiệu',
  'yourSecretsGuarded': 'Bí mật của bạn, được bảo vệ.',
  'general': 'Chung',
  'safe': 'An toàn',
  'disguiseIcon': 'Biểu tượng ngụy trang',
  'privateCamera': 'Camera riêng tư',
  'advanced': 'Nâng cao',
  'manageSubscriptions': 'Quản lý đăng ký',
  'retrieveLostFiles': 'Khôi phục tệp bị mất',
  'restoreOldVersionData': 'Khôi phục dữ liệu phiên bản cũ',
  'backUp': 'Sao lưu',
  'deviceMigration': 'Di chuyển thiết bị',
  'deviceMigrationWifi': 'Di chuyển thiết bị (WIFI)',
  'changeLanguage': 'Đổi ngôn ngữ',
  'share': 'Chia sẻ',
  'clearCache': 'Xóa bộ nhớ đệm',
  'clearMemory': 'Xóa bộ nhớ',
  'cancel': 'HỦY',
  'delete': 'XÓA',
  'remove': 'GỠ BỎ',
  'restore': 'Khôi phục',
  'save': 'LƯU',
  'create': 'TẠO',
  'change': 'ĐỔI',
  'clear': 'XÓA',
  'apply': 'ÁP DỤNG',
  'ok': 'OK',
  'undo': 'HOÀN TÁC',
  'edit': 'Sửa',
  'selectAll': 'Chọn tất cả',
  'back': 'Quay lại',
  'menu': 'Menu',
  'pictures': 'Hình ảnh',
  'videos': 'Video',
  'files': 'Tệp',
  'createNewFolder': 'Tạo thư mục mới',
  'folderName': 'Tên thư mục',
  'folderAlreadyExists': 'Thư mục đã tồn tại',
  'deleteFolder': 'Xóa thư mục?',
  'storageUsage': '0.4 GB / 10 GB',
  'hide': 'Ẩn',
  'encrypt': 'Mã hóa',
  'encrypted': 'Đã mã hóa',
  'hidden': 'Đã ẩn',
  'selected': 'đã chọn',
  'removeFiles': 'Gỡ bỏ tệp?',
  'movedToRecycleBin': 'Đã chuyển vào Thùng rác',
  'restoreToDevice': 'Khôi phục về thiết bị',
  'noFilesIn': 'Không có tệp trong {folder}',
  'tapToPickFiles': 'Nhấn + để chọn tệp và ẩn hoặc mã hóa',
  'filesUnit': 'tệp',
  'of': 'trong',
  'restoredToDownloads': 'đã khôi phục về Tải xuống',
  'moveToRecycleBinQ': 'Chuyển {count} tệp vào Thùng rác?',
  'selectFiles': 'Chọn tệp',
  'moveToVault': 'Chuyển vào Kho',
  'noFilesFound': 'Không tìm thấy tệp',
  'noMediaFiles': 'Không có tệp phương tiện trên thiết bị',
  'all': 'Tất cả',
  'images': 'Hình ảnh',
  'audio': 'Âm thanh',
  'document': 'Tài liệu',
  'encrypting': 'Đang mã hóa',
  'filesWillBeRemoved': 'Tệp sẽ bị xóa khỏi thiết bị của bạn',
  'deleteFile': 'Xóa tệp',
  'decryptionFailed': 'Giải mã thất bại',
  'unknownError': 'Đã xảy ra lỗi không xác định.',
  'videoPreviewUnavailable': 'Không thể xem trước video',
  'videoPreviewMsg': 'Phát video bị tắt trong chế độ bảo mật.\nGiải mã sang tệp tạm sẽ làm lộ nội dung.',
  'audioUnavailable': 'Không thể phát âm thanh',
  'audioUnavailableMsg': 'Phát âm thanh bị tắt trong chế độ bảo mật.\nGiải mã sang tệp tạm sẽ làm lộ nội dung.',
  'docPreviewUnavailable': 'Không thể xem trước tài liệu',
  'docPreviewMsg': 'Hiển thị tài liệu không khả dụng trong chế độ bảo mật.\nTệp vẫn được mã hóa an toàn trong kho.',
  'archiveHidden': 'Nội dung lưu trữ bị ẩn',
  'archiveHiddenMsg': 'Không thể xem trước nội dung lưu trữ.',
  'previewNotAvailable': 'Không thể xem trước',
  'previewNotAvailableMsg': 'Loại tệp này không thể xem trước.',
  'cannotRenderImage': 'Không thể hiển thị hình ảnh',
  'cannotRenderImageMsg': 'Tệp có thể bị hỏng hoặc định dạng không được hỗ trợ.',
  'fileRestoredToDownloads': 'Tệp đã khôi phục về Tải xuống',
  'failedToRestoreFile': 'Không thể khôi phục tệp',
  'changeTo': 'Đổi sang',
  'modeChangedTo': 'Đã đổi chế độ sang',
  'calculator': 'Máy tính',
  'history': 'Lịch sử',
  'passwordRecoveryTriggered': 'Đã kích hoạt khôi phục mật khẩu.',
  'searchNotes': 'Tìm ghi chú...',
  'noNotesYet': 'Chưa có ghi chú',
  'tapToCreateNote': 'Nhấn + để tạo ghi chú đầu tiên',
  'noMatchingNotes': 'Không có ghi chú phù hợp',
  'tryDifferentSearch': 'Thử từ khóa tìm kiếm khác',
  'justNow': 'Vừa xong',
  'minuteAgo': 'phút trước',
  'minutesAgo': 'phút trước',
  'hourAgo': 'giờ trước',
  'hoursAgo': 'giờ trước',
  'dayAgo': 'ngày trước',
  'daysAgo': 'ngày trước',
  'monthAgo': 'tháng trước',
  'monthsAgo': 'tháng trước',
  'yearAgo': 'năm trước',
  'yearsAgo': 'năm trước',
  'recycleBinEmpty': 'Thùng rác trống',
  'deletedFilesAppearHere': 'Tệp và ghi chú đã xóa sẽ xuất hiện ở đây',
  'emptyRecycleBin': 'Dọn sạch Thùng rác?',
  'deleteAll': 'Xóa tất cả',
  'autoDeleteWarning': 'Tệp sẽ tự động bị xóa sau 60 ngày.',
  'permanentlyDeleted': 'Đã xóa vĩnh viễn',
  'noteRestored': 'Đã khôi phục ghi chú',
  'recycleBinEmptied': 'Đã dọn sạch thùng rác',
  'fileRestoredTo': 'Tệp đã khôi phục về',
  'advertisement': 'QUẢNG CÁO',
  'secureAccessRequired': 'Yêu cầu truy cập bảo mật',
  'permissionDesc': 'Để lưu trữ và bảo vệ tệp riêng tư, ứng dụng cần quyền truy cập bộ nhớ, camera và thư viện ảnh/phương tiện.',
  'storageAccess': 'Truy cập bộ nhớ',
  'storageAccessDesc': 'Đọc & ghi tệp vào kho an toàn',
  'cameraAccess': 'Truy cập camera',
  'cameraAccessDesc': 'Chụp ảnh trực tiếp vào kho',
  'mediaAccess': 'Truy cập phương tiện',
  'mediaAccessDesc': 'Nhập ảnh, video & tệp âm thanh',
  'grantPermissions': 'Cấp quyền',
  'permissionsRequired': 'Ứng dụng cần được cấp quyền để sử dụng.',
  'permissionRequired': 'Yêu cầu quyền',
  'openSettings': 'MỞ CÀI ĐẶT',
  'allPermissionsRequired': 'Tất cả quyền phải được cấp để sử dụng ứng dụng. Vui lòng thử lại.',
  'enableInDeviceSettings': 'Quyền bộ nhớ, camera và ảnh/phương tiện cần được bật trong cài đặt thiết bị.',
  'themeManager': 'Quản lý giao diện',
  'themeManagerPremium': 'Quản lý giao diện (Premium)',
  'recycleBinSetting': 'Thùng rác',
  'recycleBinDesc': 'Sau khi tệp bị xóa, nó sẽ tự động chuyển vào Thùng rác',
  'showHighestQuality': 'Hiển thị hình ảnh chất lượng cao nhất',
  'slideshowInterval': 'Khoảng thời gian trình chiếu',
  'sec': 'giây',
  'slideshowTransition': 'Hiệu ứng chuyển tiếp',
  'slideshowRandomPlay': 'Phát ngẫu nhiên trình chiếu',
  'shakeClose': 'Lắc để đóng',
  'shakeClosePremium': 'Lắc để đóng (Premium)',
  'shakeCloseDesc': 'Lắc điện thoại để về màn hình chính',
  'playVideoMode': 'Chế độ phát video',
  'playVideoModeDesc': 'Sử dụng trình phát video tích hợp để mở và phát video',
  'selectEncryptionMode': 'Chọn chế độ mã hóa',
  'encryptionModeDesc': 'Mã hóa: Mã hóa tất cả bit của tệp, phù hợp cho tệp nhỏ, bảo mật cao.',
  'hiddenModeDesc': 'Ẩn: Chỉ xử lý tên tệp, phù hợp cho tệp lớn, bảo mật thấp.',
  'folderRecommendation': '(Không nên đặt quá nhiều tệp trong một thư mục. Với hơn 1000 tệp, nên đặt vào thư mục khác.)',
  'premiumRequiredMsg': '{feature} yêu cầu Premium. Vào Cài đặt > Quản lý đăng ký để kích hoạt.',
  'themeSetRestart': 'Đã đặt giao diện {theme}. Khởi động lại ứng dụng để áp dụng.',
  'natural': 'Tự nhiên',
  'fade': 'Mờ dần',
  'slide': 'Trượt',
  'zoom': 'Phóng to',
  'alwaysAsk': 'Luôn hỏi',
  'encryption': 'Mã hóa',
  'lockType': 'Loại khóa',
  'passwordRecoveryQuestion': 'Câu hỏi khôi phục mật khẩu',
  'screenOffAction': 'Hành động khi tắt màn hình',
  'screenOffActionDesc': 'Trạng thái ứng dụng sau khi màn hình bị khóa',
  'tempFileDeletion': 'Thời gian xóa tệp tạm',
  'tempFileDeletionDesc': 'Xóa tệp tạm đã giải mã sau khi ứng dụng bị khóa',
  'noAction': 'Không hành động',
  'lockAgain': 'Khóa lại',
  'goToHomeScreen': 'Về màn hình chính',
  'tempFileDeletionExit': 'Xóa tệp tạm đã giải mã sau khi thoát ứng dụng',
  'intruderSelfie': 'Ảnh tự chụp kẻ xâm nhập',
  'intruderSelfieDesc': 'Tự động chụp ảnh khi ai đó nhập sai mật khẩu',
  'breakInAlert': 'Cảnh báo xâm nhập',
  'breakInAlertDesc': 'Gửi thông báo khi nhập sai mật khẩu nhiều lần',
  'wrongPasswordAlert': 'Cảnh báo sai mật khẩu',
  'wrongPasswordAlertDesc': 'Số lần nhập PIN sai tối đa trước khi kích hoạt cảnh báo',
  'fakeVault': 'Kho giả',
  'fakeVaultDesc': 'Tạo kho giả truy cập bằng PIN khác. Hiển thị nội dung giả cho kẻ xâm nhập',
  'changeFakeVaultPin': 'Đổi PIN kho giả',
  'current': 'Hiện tại',
  'setFakeVaultPin': 'Đặt PIN kho giả',
  'fakeVaultPinDesc': 'Nhập PIN khác với PIN kho chính. Khi nhập PIN này, kho giả với nội dung giả sẽ được hiển thị.',
  'fakeVaultPin': 'PIN kho giả',
  'pinMinDigits': 'PIN phải có ít nhất 4 chữ số',
  'fakePinMustDiffer': 'PIN giả phải khác PIN chính',
  'flipToClose': 'Lật để đóng',
  'flipToCloseDesc': 'Khi điện thoại úp xuống, ứng dụng đóng và trở về màn hình chính',
  'attempts': 'lần thử',
  'privateCameraDesc': 'Ảnh và video chụp ở đây được lưu trực tiếp vào kho. Chúng không bao giờ xuất hiện trong thư viện ảnh.',
  'takePhoto': 'Chụp ảnh',
  'recordVideo': 'Quay video',
  'photoQuality': 'Chất lượng ảnh',
  'saveLocation': 'Vị trí lưu',
  'setDefaultQuality': 'Đặt chất lượng chụp mặc định',
  'chooseSaveFolder': 'Chọn thư mục kho để lưu ảnh chụp',
  'low': 'Thấp',
  'medium': 'Trung bình',
  'high': 'Cao',
  'maximum': 'Tối đa',
  'capturedSavedTo': 'Đã chụp và lưu vào kho',
  'failedToSaveCapture': 'Không thể lưu ảnh chụp',
  'changeCalculatorIcon': 'Đổi giao diện máy tính',
  'chooseCalculatorIcon': 'Chọn giao diện máy tính',
  'pressEqualsToUnlock': 'Nhấn nút "=" để mở khóa',
  'equalsUnlockDesc': 'Nếu bạn đã chọn mở khóa bằng PIN, bạn có thể nhập PIN vào máy tính để mở khóa. Bạn có thể yêu cầu nhấn "=" sau khi nhập PIN.',
  'fingerprintUnlock': 'Mở khóa vân tay',
  'fingerprintUnlockPremium': 'Mở khóa vân tay (Premium)',
  'fingerprintUnlockDesc': 'Dùng vân tay để vào kho từ Máy tính',
  'shortPress': 'Nhấn ngắn',
  'longPress': 'Nhấn dài',
  'fingerprintEnabled': 'Đã bật mở khóa vân tay. Bạn có thể dùng vân tay trên màn hình máy tính.',
  'changeUnlockPin': 'Đổi PIN mở khóa',
  'currentPin': 'PIN hiện tại',
  'newPin': 'PIN mới',
  'confirmNewPin': 'Xác nhận PIN mới',
  'currentPinIncorrect': 'PIN hiện tại không đúng',
  'pinsDoNotMatch': 'PIN không khớp',
  'pinChangedSuccessfully': 'Đã đổi PIN thành công',
  'pin': 'PIN',
  'password': 'Mật khẩu',
  'question': 'Câu hỏi: ',
  'answer': 'Trả lời: ',
  'recoveryQuestionDesc': 'Câu hỏi bảo mật giúp bạn đặt lại mật khẩu nếu quên. Hãy chọn câu hỏi bạn dễ nhớ. Nếu quên câu trả lời, dữ liệu mã hóa có thể bị mất.',
  'recoveryQuestionSaved': 'Đã lưu câu hỏi khôi phục',
  'whereIsBirthplace': 'Nơi sinh của tôi ở đâu?',
  'whatIsPetName': 'Tên thú cưng của tôi là gì?',
  'whatIsMotherMaidenName': 'Họ thời con gái của mẹ tôi là gì?',
  'whatWasFirstSchool': 'Trường học đầu tiên của tôi là gì?',
  'whatIsFavoriteMovie': 'Bộ phim yêu thích của tôi là gì?',
  'whatCityBornIn': 'Tôi sinh ra ở thành phố nào?',
  'activatePremium': 'Kích hoạt Premium',
  'activatePremiumQ': 'Kích hoạt tính năng Premium?',
  'premiumUnlockList': 'Điều này sẽ mở khóa:\n- Quản lý giao diện\n- Lắc để đóng\n- Mở khóa vân tay\n- Không quảng cáo',
  'premiumActive': 'Premium đang hoạt động',
  'upgradeToPremium': 'Nâng cấp lên Premium',
  'premiumActiveDesc': 'Bạn có quyền truy cập tất cả tính năng Premium.',
  'premiumUpgradeDesc': 'Mở khóa tất cả tính năng bao gồm Quản lý giao diện, Lắc để đóng, Mở khóa vân tay và hơn nữa.',
  'adFreeExperience': 'Không quảng cáo',
  'subscribeNow': 'Đăng ký ngay',
  'restorePurchases': 'Khôi phục giao dịch',
  'restoringPurchases': 'Đang khôi phục giao dịch...',
  'cancelPremium': 'HỦY PREMIUM',
  'cancelPremiumQ': 'Hủy Premium?',
  'premiumWillBeDisabled': 'Tính năng Premium sẽ bị tắt.',
  'keep': 'GIỮ',
  'premiumActivated': 'Đã kích hoạt Premium thành công!',
  'premiumStatusActive': 'Trạng thái Premium đang hoạt động',
  'noPurchasesFound': 'Không tìm thấy giao dịch trước đó',
  'backUpNow': 'Sao lưu ngay',
  'restoreTheBackup': 'Khôi phục bản sao lưu',
  'restoreBackup': 'Khôi phục bản sao lưu',
  'backupPathDesc': 'Lưu bản chụp cơ sở dữ liệu và cài đặt. Tệp của bạn đã được lưu an toàn trong .calcsafe_not_delete/ và không bị mất khi gỡ ứng dụng.',
  'restorePathDesc': 'Khôi phục cơ sở dữ liệu và cài đặt từ bản sao lưu trước đó.',
  'restoreWarning': 'Điều này sẽ thay thế dữ liệu kho hiện tại bằng bản sao lưu. Các tệp thêm sau lần sao lưu cuối có thể bị mất.\n\nBạn có chắc muốn tiếp tục?',
  'backupCompleted': 'Sao lưu thành công',
  'noBackupFound': 'Không tìm thấy tệp sao lưu',
  'backupRestoredRestart': 'Đã khôi phục bản sao lưu. Vui lòng khởi động lại ứng dụng.',
  'automaticRetrieval': 'Khôi phục tự động',
  'manualRetrieval': 'Khôi phục thủ công',
  'preventingLostFilesHelp': 'Hướng dẫn tránh mất tệp',
  'scanningVaultDir': 'Đang quét thư mục kho...',
  'retrieveDesc': 'Quét thư mục kho tìm tệp mã hóa bị mất và khôi phục.\nĐường dẫn khôi phục: PrivacySafe/LostFileRestore trong bộ nhớ.',
  'manualRecoveryInstructions': 'Hướng dẫn khôi phục tệp kho thủ công',
  'tipsToAvoidLoss': 'Mẹo tránh mất tệp trong kho',
  'noLostFilesFound': 'Không tìm thấy tệp bị mất. Tất cả tệp mã hóa trong kho được theo dõi đúng.',
  'recoveredToFiles': 'đã khôi phục vào thư mục Tệp',
  'iAmOldDevice': 'TÔI LÀ THIẾT BỊ CŨ',
  'iAmNewDevice': 'TÔI LÀ THIẾT BỊ MỚI',
  'migrationImported': 'Đã nhập di chuyển thành công! Vui lòng khởi động lại ứng dụng.',
  'noMigrationFileFound': 'Không tìm thấy tệp di chuyển.',
  'rateUs': 'Đánh giá',
  'privacyPolicy': 'Chính sách bảo mật',
  'termsOfService': 'Điều khoản dịch vụ',
  'developedBy': 'Phát triển bởi  ',
  'rememberMyChoice': 'Ghi nhớ lựa chọn',
  'tips': 'MẸO',
  'chooseOneFolder': 'Vui lòng chọn một thư mục',
  'newFolder': 'Thư mục mới',
  'scanComplete': 'Quét hoàn tất',
  'scanningOldVersion': 'Đang quét dữ liệu phiên bản cũ...',
  'cacheClearMsg': 'Xóa {size} dữ liệu đệm? Tệp kho sẽ không bị xóa.',
  'cacheCleared': 'Đã xóa bộ nhớ đệm',
  'memoryCleared': 'Đã xóa bộ nhớ',
  'clearMemoryDesc': 'Xóa tệp tạm đã giải mã? Tệp kho sẽ không bị ảnh hưởng.',
  'captureVideo': 'Quay video',
  'allFiles': 'Tất cả tệp',
  'audios': 'Âm thanh',
  'folderCreatedMsg': 'Đã tạo thư mục "{name}"',
  'createSubfolder': 'Tạo thư mục con',
  'subfolderName': 'Tên thư mục con',
  'subfolderAlreadyExists': 'Thư mục con đã tồn tại',
  'subfolderCreatedMsg': 'Đã tạo thư mục con "{name}"',
  'deleteSubfolder': 'Xóa thư mục con?',
  'deleteSubfolderWithFiles': 'Xóa "{folder}" và chuyển {count} tệp vào Thùng rác?',
  'deleteEmptySubfolderQ': 'Xóa thư mục con trống "{folder}"?',
  'subfolderDeletedMsg': 'Đã xóa thư mục con "{folder}"',
  'subfolderDeletedWithFilesMsg': 'Đã xóa thư mục con "{folder}", {count} tệp đã chuyển vào Thùng rác',
  'subfoldersCount': '{count} thư mục con',
  'calculatorVault': 'CalcSafe',
  'storagePermissionMsg': 'Ứng dụng cần quyền truy cập bộ nhớ, camera và ảnh/phương tiện để hoạt động.',
  'grant': 'Cấp',
  'welcome': 'Chào mừng!',
  'setupPasswordDesc': 'Vui lòng thiết lập bảo vệ mật khẩu.\nNhấn Tiếp để tiếp tục.',
  'next': 'Tiếp',
  'recoveryQuestionTitle': 'Câu hỏi khôi phục',
  'securityQuestionChooseDesc': 'Chọn câu hỏi bảo mật để bạn có thể khôi phục mật khẩu nếu quên.',
  'yourAnswer': 'Câu trả lời',
  'typeYourAnswer': 'Nhập câu trả lời',
  'securityQuestionHelpText': 'Câu hỏi bảo mật giúp bạn đặt lại mật khẩu nếu quên. Hãy chọn câu hỏi bạn dễ nhớ.',
  'pleaseEnterAnswer': 'Vui lòng nhập câu trả lời.',
  'confirm': 'Xác nhận',
  'pleaseEnterRecoveryAnswer': 'Vui lòng nhập câu trả lời cho câu hỏi khôi phục.',
  'somePermissionsNotGranted': 'Một số quyền chưa được cấp. Vui lòng thử lại.',
  'pleaseGrantPermission': 'Vui lòng cấp quyền để sử dụng ứng dụng.',
  'passwordOnlyNumbers': 'Mật khẩu chỉ được chứa số',
  'setPassword': 'Đặt mật khẩu',
  'setPasswordDesc': 'Vui lòng nhập mật khẩu 4–8 chữ số vào máy tính và nhấn "=" để xác nhận.',
  'confirmPasswordTitle': 'Xác nhận mật khẩu',
  'confirmPasswordDesc': 'Vui lòng nhập lại mật khẩu và nhấn "=" để xác nhận.',
  'mismatchTitle': 'Không khớp',
  'passwordMismatchDesc': 'Mật khẩu không khớp. Vui lòng nhập lại.',
  'invalidPasswordTitle': 'Mật khẩu không hợp lệ',
  'passwordLengthError': 'Mật khẩu phải có 4–8 chữ số.',
  'tooManyWrongAttempts': 'Quá nhiều lần nhập sai ({max}). Đã chụp ảnh.',
  'authenticateToUnlock': 'Xác thực để mở kho',
  'sharingFile': 'Đang chia sẻ tệp...',
  'fileUnhiddenRestored': 'Tệp đã hiện và khôi phục về thiết bị',
  'movedTo': 'Đã chuyển đến',
  'noFiles': 'Không có tệp',
  'unhide': 'Hiện',
  'restoreFileToDevice': 'Khôi phục tệp về thiết bị',
  'move': 'Di chuyển',
  'moveToAnotherFolder': 'Di chuyển sang thư mục khác',
  'openWith': 'Mở bằng',
  'openUsingAnotherApp': 'Mở bằng ứng dụng khác',
  'openingExternalApp': 'Đang mở bằng ứng dụng ngoài...',
  'moveToRecycleBinFileQ': 'Chuyển "{name}" vào Thùng rác?',
  'failedUnlockAttempts': '{count} lần mở khóa thất bại được phát hiện khi bạn vắng mặt.',
  'lastAttempt': 'Lần thử cuối',
  'darkMode': 'Chế độ tối',
  'lightMode': 'Chế độ sáng',
  'veryImportant': 'Rất quan trọng',
  'infoRecoveryCode': '1. Nếu bạn quên mật khẩu, bạn có thể khôi phục bằng cách nhập "11223344" vào Máy tính và nhấn nút "=". Sau đó trả lời câu hỏi bảo mật để khôi phục.',
  'infoReinstall': '2. Nếu bạn vô tình gỡ cài đặt ứng dụng, bạn cần cài đặt lại. Sau đó nhập cùng mã PIN để tiếp tục xem dữ liệu đã mã hóa.',
  'infoStoragePath': '3. Các tệp mã hóa được lưu trong thư mục .calcsafe_not_delete trên bộ nhớ thiết bị. Thư mục này không bị xóa khi gỡ ứng dụng. Vui lòng không xóa bất kỳ tệp nào trong thư mục đó.',
  'infoFilesOnDevice': '4. Tệp của bạn chỉ được lưu trên thiết bị, vui lòng sao lưu trước khi khôi phục cài đặt gốc hoặc đổi thiết bị.',
  'infoBackupData': '5. Vui lòng sao lưu dữ liệu mã hóa thường xuyên để tránh mất dữ liệu.',
  'infoDoNotClean': '6. Không dọn dẹp bất kỳ tệp nào trong CalcSafe khi sử dụng công cụ dọn dẹp.',
  'gotIt': 'ĐÃ HIỂU',
  'passwordRecovery': 'Khôi phục mật khẩu',
  'enterAnswerToRecover': 'Nhập câu trả lời cho câu hỏi bảo mật để mở khóa kho.',
  'incorrectAnswer': 'Câu trả lời không đúng. Vui lòng thử lại.',
  'vaultUnlocked': 'Mở khóa kho thành công.',
  'noRecoveryQuestionSet': 'Chưa thiết lập câu hỏi khôi phục. Vui lòng thiết lập trong Cài đặt > Câu hỏi khôi phục.',
  'enterNewPasswordDesc': 'Nhập mật khẩu mới gồm 4–8 chữ số.',
  'confirmNewPasswordDesc': 'Nhập lại mật khẩu mới để xác nhận.',
  'passwordResetSuccess': 'Đã đặt lại mật khẩu thành công.',

  // Backup screen
  'backupFailed': 'Sao lưu thất bại: {error}',
  'restoreFailed': 'Khôi phục thất bại: {error}',

  // Device migration screen
  'migrationDescWifi': 'Chuyển tệp kho giữa các thiết bị bằng WiFi.\n\nCả hai thiết bị phải cùng mạng WiFi.',
  'migrationDescUsb': 'Chuyển tệp kho giữa các thiết bị qua chia sẻ tệp.\n\nXuất kho thành tệp di chuyển để chuyển sang thiết bị mới.',
  'exportFailed': 'Xuất thất bại: {error}',
  'importFailed': 'Nhập thất bại: {error}',
  'importInstructions': 'Hướng dẫn nhập',
  'noMigrationFileInstructions': 'Không tìm thấy tệp di chuyển.\n\nCác bước nhập:\n1. Trên thiết bị CŨ, nhấn "TÔI LÀ THIẾT BỊ CŨ" để xuất\n2. Chuyển tệp sang thiết bị này qua {method}\n3. Lưu tệp vào:\n   PrivacySafe/Migration/vault_migration.json\n4. Quay lại đây và nhấn "TÔI LÀ THIẾT BỊ MỚI" lần nữa',
  'wifiSharing': 'chia sẻ WiFi',
  'usbBluetoothEmail': 'USB/Bluetooth/Email',

  // Media viewer info
  'info': 'Thông tin',
  'fileInformation': 'Thông tin tệp',
  'fileName': 'Tên tệp',
  'fileSize': 'Kích thước tệp',
  'addedTime': 'Thời gian thêm',
  'createdTime': 'Thời gian tạo',
  'filePath': 'Đường dẫn tệp',
  'originalPath': 'Đường dẫn gốc',
  'encryptionMode': 'Chế độ mã hóa',
  'imageSize': 'Kích thước hình',

  // Intruder selfie screen
  'intruderSelfies': 'Ảnh kẻ xâm nhập',
  'deleteAllSelfies': 'Xóa tất cả ảnh',
  'deleteAllSelfiesConfirm': 'Bạn có chắc muốn xóa tất cả ảnh kẻ xâm nhập?',
  'noIntruderSelfies': 'Không có ảnh kẻ xâm nhập',
  'intruderSelfieEmptyDesc': 'Khi ai đó nhập sai mật khẩu, ảnh sẽ được chụp và hiển thị ở đây.',
  'intruderSelfieTitle': 'Ảnh kẻ xâm nhập',

  // Recovery question screen
  'passwordRecoveryQuestionTitle': 'Câu hỏi khôi phục mật khẩu',

  // Retrieve files screen
  'noVaultDataFound': 'Không tìm thấy thư mục dữ liệu kho',
  'noLostFilesFoundDesc': 'Không tìm thấy tệp bị mất. Tất cả tệp mã hóa trong kho được theo dõi đúng.',
  'foundLostFiles': 'Tìm thấy {count} tệp bị mất',
  'foundLostFilesDesc': 'Tìm thấy {count} tệp mã hóa không được theo dõi trong kho.\n\nCó thể từ phiên bản ứng dụng trước hoặc thao tác bị lỗi.\n\nBạn có muốn khôi phục chúng vào thư mục Tệp?',
  'recover': 'KHÔI PHỤC',
  'filesRecoveredToFolder': '{count} tệp đã khôi phục vào thư mục Tệp',
  'scanError': 'Lỗi quét: {error}',
  'manualRetrievalInstructions': 'Để khôi phục tệp thủ công:\n\n1. Kết nối thiết bị với máy tính qua USB\n2. Điều hướng đến bộ nhớ thiết bị\n3. Tìm thư mục .calcsafe_not_delete/.vault_data\n4. Sao chép tệp .enc vào:\n   PrivacySafe/LostFileRestore/\n5. Chạy Khôi phục tự động lần nữa\n\nLưu ý: Tệp được mã hóa và chỉ có thể giải mã bởi ứng dụng này.',
  'manualRetrievalSubtitle': 'Hướng dẫn khôi phục tệp kho thủ công',
  'preventingLostFilesTitle': 'Tránh mất tệp',
  'preventingLostFilesInstructions': 'Để tránh mất tệp:\n\n1. Sao lưu thường xuyên\n   Vào Cài đặt > Sao lưu > Sao lưu ngay\n\n2. Không tắt ứng dụng đột ngột\n   Khi tệp đang được mã hóa\n\n3. Giữ đủ dung lượng\n   Dung lượng thấp có thể gây lỗi mã hóa\n\n4. Không xóa dữ liệu ứng dụng\n   Điều này sẽ xóa tất cả bản ghi kho\n\n5. Sử dụng Di chuyển thiết bị\n   Khi đổi điện thoại, dùng công cụ di chuyển\n   thay vì chuyển tệp thủ công',
  'preventingLostFilesSubtitle': 'Mẹo tránh mất tệp trong kho',
  'automaticRetrievalSubtitle': 'Quét thư mục kho tìm tệp mã hóa bị mất và khôi phục.\nĐường dẫn khôi phục: PrivacySafe/LostFileRestore trong bộ nhớ.',

  // Private camera screen
  'cameraError': 'Lỗi camera: {error}',
  'takePhotoSubtitle': 'Chụp ảnh trực tiếp vào kho',
  'recordVideoSubtitle': 'Quay video trực tiếp vào kho',

  // File browser filter labels
  'filterAll': 'Tất cả',
  'filterImages': 'Hình ảnh',
  'filterVideos': 'Video',
  'filterAudio': 'Âm thanh',
};

// ── Korean ───────────────────────────────────────────────────────────────
const _ko = <String, String>{
  'vault': '금고',
  'notes': '메모',
  'recycleBin': '휴지통',
  'settings': '설정',
  'about': '정보',
  'yourSecretsGuarded': '당신의 비밀을 지킵니다.',
  'general': '일반',
  'safe': '보안',
  'disguiseIcon': '위장 아이콘',
  'privateCamera': '비공개 카메라',
  'advanced': '고급',
  'manageSubscriptions': '구독 관리',
  'retrieveLostFiles': '분실 파일 복구',
  'restoreOldVersionData': '이전 버전 데이터 복원',
  'backUp': '백업',
  'deviceMigration': '기기 이전',
  'deviceMigrationWifi': '기기 이전 (WIFI)',
  'changeLanguage': '언어 변경',
  'share': '공유',
  'clearCache': '캐시 지우기',
  'clearMemory': '메모리 지우기',
  'cancel': '취소',
  'delete': '삭제',
  'remove': '제거',
  'restore': '복원',
  'save': '저장',
  'create': '생성',
  'change': '변경',
  'clear': '지우기',
  'apply': '적용',
  'ok': '확인',
  'undo': '실행취소',
  'edit': '편집',
  'selectAll': '전체 선택',
  'back': '뒤로',
  'menu': '메뉴',
  'pictures': '사진',
  'videos': '동영상',
  'files': '파일',
  'createNewFolder': '새 폴더 만들기',
  'folderName': '폴더 이름',
  'folderAlreadyExists': '폴더가 이미 존재합니다',
  'deleteFolder': '폴더를 삭제하시겠습니까?',
  'storageUsage': '0.4 GB / 10 GB',
  'hide': '숨기기',
  'encrypt': '암호화',
  'encrypted': '암호화됨',
  'hidden': '숨김',
  'selected': '선택됨',
  'removeFiles': '파일을 제거하시겠습니까?',
  'movedToRecycleBin': '휴지통으로 이동됨',
  'restoreToDevice': '기기로 복원',
  'noFilesIn': '{folder}에 파일 없음',
  'tapToPickFiles': '+ 를 눌러 파일을 선택하고 숨기거나 암호화하세요',
  'filesUnit': '개 파일',
  'of': '중',
  'restoredToDownloads': '다운로드로 복원됨',
  'moveToRecycleBinQ': '{count}개 파일을 휴지통으로 이동하시겠습니까?',
  'selectFiles': '파일 선택',
  'moveToVault': '금고로 이동',
  'noFilesFound': '파일을 찾을 수 없음',
  'noMediaFiles': '기기에 미디어 파일이 없습니다',
  'all': '전체',
  'images': '이미지',
  'audio': '오디오',
  'document': '문서',
  'encrypting': '암호화 중',
  'filesWillBeRemoved': '파일이 기기에서 삭제됩니다',
  'deleteFile': '파일 삭제',
  'decryptionFailed': '복호화 실패',
  'unknownError': '알 수 없는 오류가 발생했습니다.',
  'videoPreviewUnavailable': '동영상 미리보기 불가',
  'videoPreviewMsg': '보안 모드에서는 동영상 재생이 비활성화됩니다.\n임시 파일로 복호화하면 콘텐츠가 노출됩니다.',
  'audioUnavailable': '오디오 재생 불가',
  'audioUnavailableMsg': '보안 모드에서는 오디오 재생이 비활성화됩니다.\n임시 파일로 복호화하면 콘텐츠가 노출됩니다.',
  'docPreviewUnavailable': '문서 미리보기 불가',
  'docPreviewMsg': '보안 모드에서는 문서 렌더링을 사용할 수 없습니다.\n파일은 금고에서 안전하게 암호화된 상태로 유지됩니다.',
  'archiveHidden': '압축 파일 내용 숨김',
  'archiveHiddenMsg': '압축 파일 내용을 미리 볼 수 없습니다.',
  'previewNotAvailable': '미리보기 불가',
  'previewNotAvailableMsg': '이 파일 형식은 미리 볼 수 없습니다.',
  'cannotRenderImage': '이미지를 렌더링할 수 없음',
  'cannotRenderImageMsg': '파일이 손상되었거나 지원되지 않는 형식입니다.',
  'fileRestoredToDownloads': '파일이 다운로드로 복원됨',
  'failedToRestoreFile': '파일 복원 실패',
  'changeTo': '변경:',
  'modeChangedTo': '모드 변경됨:',
  'calculator': '계산기',
  'history': '기록',
  'passwordRecoveryTriggered': '비밀번호 복구가 시작되었습니다.',
  'searchNotes': '메모 검색...',
  'noNotesYet': '메모가 없습니다',
  'tapToCreateNote': '+ 를 눌러 첫 번째 메모를 만드세요',
  'noMatchingNotes': '일치하는 메모 없음',
  'tryDifferentSearch': '다른 검색어를 시도하세요',
  'justNow': '방금',
  'minuteAgo': '분 전',
  'minutesAgo': '분 전',
  'hourAgo': '시간 전',
  'hoursAgo': '시간 전',
  'dayAgo': '일 전',
  'daysAgo': '일 전',
  'monthAgo': '개월 전',
  'monthsAgo': '개월 전',
  'yearAgo': '년 전',
  'yearsAgo': '년 전',
  'recycleBinEmpty': '휴지통이 비어 있습니다',
  'deletedFilesAppearHere': '삭제된 파일과 메모가 여기에 표시됩니다',
  'emptyRecycleBin': '휴지통을 비우시겠습니까?',
  'deleteAll': '모두 삭제',
  'autoDeleteWarning': '파일은 60일 후 자동으로 삭제됩니다.',
  'permanentlyDeleted': '영구 삭제됨',
  'noteRestored': '메모 복원됨',
  'recycleBinEmptied': '휴지통이 비워졌습니다',
  'fileRestoredTo': '파일 복원 위치:',
  'advertisement': '광고',
  'secureAccessRequired': '보안 접근 필요',
  'permissionDesc': '개인 파일을 안전하게 저장하고 보호하려면 기기 저장소, 카메라 및 사진/미디어 접근 권한이 필요합니다.',
  'storageAccess': '저장소 접근',
  'storageAccessDesc': '안전한 금고에 파일 읽기 및 쓰기',
  'cameraAccess': '카메라 접근',
  'cameraAccessDesc': '금고에 직접 사진 촬영',
  'mediaAccess': '미디어 접근',
  'mediaAccessDesc': '사진, 동영상 및 오디오 파일 가져오기',
  'grantPermissions': '권한 부여',
  'permissionsRequired': '앱을 사용하려면 권한이 필요합니다.',
  'permissionRequired': '권한 필요',
  'openSettings': '설정 열기',
  'allPermissionsRequired': '앱을 사용하려면 모든 권한이 부여되어야 합니다. 다시 시도해 주세요.',
  'enableInDeviceSettings': '저장소, 카메라 및 사진/미디어 권한을 기기 설정에서 활성화해 주세요.',
  'themeManager': '테마 관리',
  'themeManagerPremium': '테마 관리 (프리미엄)',
  'recycleBinSetting': '휴지통',
  'recycleBinDesc': '파일 삭제 시 자동으로 휴지통으로 이동',
  'showHighestQuality': '최고 화질로 이미지 표시',
  'slideshowInterval': '슬라이드쇼 간격',
  'sec': '초',
  'slideshowTransition': '슬라이드쇼 전환',
  'slideshowRandomPlay': '슬라이드쇼 랜덤 재생',
  'shakeClose': '흔들어서 닫기',
  'shakeClosePremium': '흔들어서 닫기 (프리미엄)',
  'shakeCloseDesc': '폰을 흔들면 홈 화면으로 이동',
  'playVideoMode': '동영상 재생 모드',
  'playVideoModeDesc': '앱 내장 동영상 플레이어로 동영상 열기 및 재생',
  'selectEncryptionMode': '암호화 모드 선택',
  'encryptionModeDesc': '암호화: 파일의 모든 비트를 암호화하며 작은 고보안 파일에 적합합니다.',
  'hiddenModeDesc': '숨김: 파일 이름만 처리하며 큰 저보안 파일에 적합합니다.',
  'folderRecommendation': '(하나의 폴더에 너무 많은 파일을 넣지 마세요. 1000개 이상의 파일은 다른 폴더에 넣는 것을 권장합니다.)',
  'premiumRequiredMsg': '{feature}은(는) 프리미엄이 필요합니다. 설정 > 구독 관리에서 활성화하세요.',
  'themeSetRestart': '테마가 {theme}(으)로 설정됨. 앱을 재시작하세요.',
  'natural': '자연',
  'fade': '페이드',
  'slide': '슬라이드',
  'zoom': '줌',
  'alwaysAsk': '항상 묻기',
  'encryption': '암호화',
  'lockType': '잠금 유형',
  'passwordRecoveryQuestion': '비밀번호 복구 질문',
  'screenOffAction': '화면 끄기 동작',
  'screenOffActionDesc': '화면 잠금 후 앱 상태',
  'tempFileDeletion': '임시 파일 삭제 시간',
  'tempFileDeletionDesc': '앱 잠금 후 복호화된 임시 파일 삭제',
  'noAction': '동작 없음',
  'lockAgain': '다시 잠금',
  'goToHomeScreen': '홈 화면으로 이동',
  'tempFileDeletionExit': '앱 종료 후 복호화된 임시 파일 삭제',
  'intruderSelfie': '침입자 셀카',
  'intruderSelfieDesc': '잘못된 비밀번호 입력 시 자동으로 사진 촬영',
  'breakInAlert': '침입 알림',
  'breakInAlertDesc': '잘못된 비밀번호를 여러 번 입력하면 알림 전송',
  'wrongPasswordAlert': '잘못된 비밀번호 알림',
  'wrongPasswordAlertDesc': '알림 트리거 전 최대 잘못된 PIN 시도 횟수',
  'fakeVault': '가짜 금고',
  'fakeVaultDesc': '다른 PIN으로 접근 가능한 가짜 금고 생성. 침입자에게 가짜 콘텐츠 표시',
  'changeFakeVaultPin': '가짜 금고 PIN 변경',
  'current': '현재',
  'setFakeVaultPin': '가짜 금고 PIN 설정',
  'fakeVaultPinDesc': '메인 금고 PIN과 다른 PIN을 입력하세요. 이 PIN을 입력하면 가짜 콘텐츠가 있는 가짜 금고가 표시됩니다.',
  'fakeVaultPin': '가짜 금고 PIN',
  'pinMinDigits': 'PIN은 최소 4자리여야 합니다',
  'fakePinMustDiffer': '가짜 PIN은 메인 PIN과 달라야 합니다',
  'flipToClose': '뒤집어서 닫기',
  'flipToCloseDesc': '폰을 뒤집으면 앱이 닫히고 홈 화면으로 돌아갑니다',
  'attempts': '회 시도',
  'privateCameraDesc': '여기서 촬영한 사진과 동영상은 금고에 직접 저장됩니다. 갤러리에 표시되지 않습니다.',
  'takePhoto': '사진 촬영',
  'recordVideo': '동영상 녹화',
  'photoQuality': '사진 품질',
  'saveLocation': '저장 위치',
  'setDefaultQuality': '기본 촬영 품질 설정',
  'chooseSaveFolder': '촬영물을 저장할 금고 폴더 선택',
  'low': '낮음',
  'medium': '보통',
  'high': '높음',
  'maximum': '최대',
  'capturedSavedTo': '촬영 후 금고에 저장됨',
  'failedToSaveCapture': '촬영물 저장 실패',
  'changeCalculatorIcon': '계산기 테마 변경',
  'chooseCalculatorIcon': '계산기 테마 선택',
  'pressEqualsToUnlock': '"=" 버튼을 눌러 잠금 해제',
  'equalsUnlockDesc': 'PIN으로 잠금 해제를 선택한 경우 계산기에 PIN을 입력하여 잠금을 해제할 수 있습니다. PIN 입력 후 "="을 누르도록 요구할 수 있습니다.',
  'fingerprintUnlock': '지문 잠금 해제',
  'fingerprintUnlockPremium': '지문 잠금 해제 (프리미엄)',
  'fingerprintUnlockDesc': '지문으로 계산기에서 금고에 접근',
  'shortPress': '짧게 누르기',
  'longPress': '길게 누르기',
  'fingerprintEnabled': '지문 잠금 해제가 활성화되었습니다. 계산기 화면에서 지문을 사용할 수 있습니다.',
  'changeUnlockPin': '잠금 해제 PIN 변경',
  'currentPin': '현재 PIN',
  'newPin': '새 PIN',
  'confirmNewPin': '새 PIN 확인',
  'currentPinIncorrect': '현재 PIN이 올바르지 않습니다',
  'pinsDoNotMatch': 'PIN이 일치하지 않습니다',
  'pinChangedSuccessfully': 'PIN이 성공적으로 변경되었습니다',
  'pin': 'PIN',
  'password': '비밀번호',
  'question': '질문: ',
  'answer': '답변: ',
  'recoveryQuestionDesc': '보안 질문을 통해 비밀번호를 잊은 경우 재설정할 수 있습니다. 쉽게 기억할 수 있는 질문을 선택하세요. 답변을 잊으면 암호화된 데이터가 손실될 수 있습니다.',
  'recoveryQuestionSaved': '복구 질문 저장됨',
  'whereIsBirthplace': '내 출생지는 어디인가요?',
  'whatIsPetName': '내 반려동물 이름은?',
  'whatIsMotherMaidenName': '어머니의 결혼 전 성은?',
  'whatWasFirstSchool': '첫 번째 학교는?',
  'whatIsFavoriteMovie': '좋아하는 영화는?',
  'whatCityBornIn': '어느 도시에서 태어났나요?',
  'activatePremium': '프리미엄 활성화',
  'activatePremiumQ': '프리미엄 기능을 활성화하시겠습니까?',
  'premiumUnlockList': '다음이 잠금 해제됩니다:\n- 테마 관리\n- 흔들어서 닫기\n- 지문 잠금 해제\n- 광고 없는 환경',
  'premiumActive': '프리미엄 활성',
  'upgradeToPremium': '프리미엄으로 업그레이드',
  'premiumActiveDesc': '모든 프리미엄 기능을 사용할 수 있습니다.',
  'premiumUpgradeDesc': '테마 관리, 흔들어서 닫기, 지문 잠금 해제 등 모든 기능을 잠금 해제하세요.',
  'adFreeExperience': '광고 없는 환경',
  'subscribeNow': '지금 구독',
  'restorePurchases': '구매 복원',
  'restoringPurchases': '구매 복원 중...',
  'cancelPremium': '프리미엄 취소',
  'cancelPremiumQ': '프리미엄을 취소하시겠습니까?',
  'premiumWillBeDisabled': '프리미엄 기능이 비활성화됩니다.',
  'keep': '유지',
  'premiumActivated': '프리미엄이 성공적으로 활성화되었습니다!',
  'premiumStatusActive': '프리미엄 상태가 활성입니다',
  'noPurchasesFound': '이전 구매를 찾을 수 없습니다',
  'backUpNow': '지금 백업',
  'restoreTheBackup': '백업 복원',
  'restoreBackup': '백업 복원',
  'backupPathDesc': '금고 데이터베이스와 설정의 스냅샷을 저장합니다. 파일은 이미 .calcsafe_not_delete/에 안전하게 저장되어 앱 삭제 후에도 유지됩니다.',
  'restorePathDesc': '이전 백업 스냅샷에서 금고 데이터베이스와 설정을 복원합니다.',
  'restoreWarning': '현재 금고 데이터가 백업으로 대체됩니다. 마지막 백업 이후 추가된 파일이 손실될 수 있습니다.\n\n계속하시겠습니까?',
  'backupCompleted': '백업이 성공적으로 완료되었습니다',
  'noBackupFound': '백업 파일을 찾을 수 없습니다',
  'backupRestoredRestart': '백업이 성공적으로 복원되었습니다. 앱을 재시작해 주세요.',
  'automaticRetrieval': '자동 복구',
  'manualRetrieval': '수동 복구',
  'preventingLostFilesHelp': '파일 분실 방지 도움말',
  'scanningVaultDir': '금고 디렉토리 스캔 중...',
  'retrieveDesc': '금고 디렉토리에서 고아 암호화 파일을 스캔하고 복구합니다.\n복구 경로: 내부 저장소의 PrivacySafe/LostFileRestore 폴더.',
  'manualRecoveryInstructions': '금고 파일 수동 복구 지침',
  'tipsToAvoidLoss': '금고 파일 분실 방지 팁',
  'noLostFilesFound': '분실 파일이 없습니다. 금고의 모든 암호화 파일이 올바르게 추적됩니다.',
  'recoveredToFiles': '파일 폴더로 복구됨',
  'iAmOldDevice': '이전 기기입니다',
  'iAmNewDevice': '새 기기입니다',
  'migrationImported': '이전이 성공적으로 가져왔습니다! 앱을 재시작해 주세요.',
  'noMigrationFileFound': '이전 파일을 찾을 수 없습니다.',
  'rateUs': '평가하기',
  'privacyPolicy': '개인정보 보호정책',
  'termsOfService': '서비스 약관',
  'developedBy': '개발:  ',
  'rememberMyChoice': '선택 기억하기',
  'tips': '팁',
  'chooseOneFolder': '폴더를 하나 선택하세요',
  'newFolder': '새 폴더',
  'scanComplete': '스캔 완료',
  'scanningOldVersion': '이전 버전 데이터 스캔 중...',
  'cacheClearMsg': '{size}의 캐시 데이터를 지우시겠습니까? 금고 파일은 삭제되지 않습니다.',
  'cacheCleared': '캐시가 성공적으로 지워졌습니다',
  'memoryCleared': '메모리가 성공적으로 지워졌습니다',
  'clearMemoryDesc': '복호화된 임시 파일을 메모리에서 지우시겠습니까? 금고 파일은 영향받지 않습니다.',
  'captureVideo': '동영상 촬영',
  'allFiles': '모든 파일',
  'audios': '오디오',
  'folderCreatedMsg': '폴더 "{name}" 생성됨',
  'createSubfolder': '하위 폴더 만들기',
  'subfolderName': '하위 폴더 이름',
  'subfolderAlreadyExists': '하위 폴더가 이미 존재합니다',
  'subfolderCreatedMsg': '하위 폴더 "{name}" 생성됨',
  'deleteSubfolder': '하위 폴더를 삭제하시겠습니까?',
  'deleteSubfolderWithFiles': '"{folder}"을(를) 삭제하고 {count}개 파일을 휴지통으로 이동하시겠습니까?',
  'deleteEmptySubfolderQ': '빈 하위 폴더 "{folder}"을(를) 삭제하시겠습니까?',
  'subfolderDeletedMsg': '하위 폴더 "{folder}" 삭제됨',
  'subfolderDeletedWithFilesMsg': '하위 폴더 "{folder}" 삭제됨, {count}개 파일이 휴지통으로 이동됨',
  'subfoldersCount': '{count}개의 하위 폴더',
  'calculatorVault': 'CalcSafe',
  'storagePermissionMsg': '이 앱은 정상 작동을 위해 저장소, 카메라 및 사진/미디어 권한이 필요합니다.',
  'grant': '허용',
  'welcome': '환영합니다!',
  'setupPasswordDesc': '비밀번호 보호를 설정하세요.\n계속하려면 다음을 누르세요.',
  'next': '다음',
  'recoveryQuestionTitle': '복구 질문',
  'securityQuestionChooseDesc': '비밀번호를 잊었을 때 복구할 수 있도록 보안 질문을 선택하세요.',
  'yourAnswer': '답변',
  'typeYourAnswer': '답변을 입력하세요',
  'securityQuestionHelpText': '보안 질문을 통해 비밀번호를 잊은 경우 재설정할 수 있습니다. 쉽게 기억할 수 있는 질문을 선택하세요.',
  'pleaseEnterAnswer': '답변을 입력하세요.',
  'confirm': '확인',
  'pleaseEnterRecoveryAnswer': '복구 질문에 대한 답변을 입력하세요.',
  'somePermissionsNotGranted': '일부 권한이 부여되지 않았습니다. 다시 시도해 주세요.',
  'pleaseGrantPermission': '앱을 사용하려면 권한을 부여해 주세요.',
  'passwordOnlyNumbers': '비밀번호는 숫자만 포함할 수 있습니다',
  'setPassword': '비밀번호 설정',
  'setPasswordDesc': '계산기에 4–8자리 비밀번호를 입력하고 "="을 눌러 확인하세요.',
  'confirmPasswordTitle': '비밀번호 확인',
  'confirmPasswordDesc': '비밀번호를 다시 입력하고 "="을 눌러 확인하세요.',
  'mismatchTitle': '불일치',
  'passwordMismatchDesc': '비밀번호가 일치하지 않습니다. 다시 입력해 주세요.',
  'invalidPasswordTitle': '유효하지 않은 비밀번호',
  'passwordLengthError': '비밀번호는 4–8자리여야 합니다.',
  'tooManyWrongAttempts': '너무 많은 오류 시도 ({max}). 셀카가 촬영되었습니다.',
  'authenticateToUnlock': '금고를 열려면 인증하세요',
  'sharingFile': '파일 공유 중...',
  'fileUnhiddenRestored': '파일이 숨김 해제되어 기기로 복원됨',
  'movedTo': '이동됨:',
  'noFiles': '파일 없음',
  'unhide': '숨김 해제',
  'restoreFileToDevice': '파일을 기기로 복원',
  'move': '이동',
  'moveToAnotherFolder': '다른 폴더로 이동',
  'openWith': '다른 앱으로 열기',
  'openUsingAnotherApp': '다른 앱으로 열기',
  'openingExternalApp': '외부 앱으로 여는 중...',
  'moveToRecycleBinFileQ': '"{name}"을(를) 휴지통으로 이동하시겠습니까?',
  'failedUnlockAttempts': '부재 중 {count}회 잠금 해제 실패가 감지되었습니다.',
  'lastAttempt': '마지막 시도',
};

// ── Japanese ─────────────────────────────────────────────────────────────
const _ja = <String, String>{
  'vault': '金庫',
  'notes': 'メモ',
  'recycleBin': 'ごみ箱',
  'settings': '設定',
  'about': '情報',
  'yourSecretsGuarded': 'あなたの秘密を守ります。',
  'general': '一般',
  'safe': 'セキュリティ',
  'disguiseIcon': '偽装アイコン',
  'privateCamera': 'プライベートカメラ',
  'advanced': '詳細設定',
  'manageSubscriptions': 'サブスクリプション管理',
  'retrieveLostFiles': '失われたファイルを復元',
  'restoreOldVersionData': '旧バージョンデータを復元',
  'backUp': 'バックアップ',
  'deviceMigration': 'デバイス移行',
  'deviceMigrationWifi': 'デバイス移行 (WIFI)',
  'changeLanguage': '言語変更',
  'share': '共有',
  'clearCache': 'キャッシュクリア',
  'clearMemory': 'メモリクリア',
  'cancel': 'キャンセル',
  'delete': '削除',
  'remove': '除去',
  'restore': '復元',
  'save': '保存',
  'create': '作成',
  'change': '変更',
  'clear': 'クリア',
  'apply': '適用',
  'ok': 'OK',
  'undo': '元に戻す',
  'edit': '編集',
  'selectAll': 'すべて選択',
  'back': '戻る',
  'menu': 'メニュー',
  'pictures': '写真',
  'videos': '動画',
  'files': 'ファイル',
  'createNewFolder': '新しいフォルダを作成',
  'folderName': 'フォルダ名',
  'folderAlreadyExists': 'フォルダは既に存在します',
  'deleteFolder': 'フォルダを削除しますか？',
  'hide': '非表示',
  'encrypt': '暗号化',
  'encrypted': '暗号化済み',
  'hidden': '非表示',
  'selected': '選択済み',
  'removeFiles': 'ファイルを除去しますか？',
  'movedToRecycleBin': 'ごみ箱に移動しました',
  'restoreToDevice': 'デバイスに復元',
  'noFilesIn': '{folder}にファイルがありません',
  'tapToPickFiles': '+をタップしてファイルを選択し、非表示または暗号化します',
  'filesUnit': 'ファイル',
  'of': '/',
  'restoredToDownloads': 'ダウンロードに復元済み',
  'moveToRecycleBinQ': '{count}個のファイルをごみ箱に移動しますか？',
  'selectFiles': 'ファイルを選択',
  'moveToVault': '金庫に移動',
  'noFilesFound': 'ファイルが見つかりません',
  'noMediaFiles': 'デバイスにメディアファイルがありません',
  'all': 'すべて',
  'images': '画像',
  'audio': 'オーディオ',
  'document': 'ドキュメント',
  'encrypting': '暗号化中',
  'filesWillBeRemoved': 'ファイルはデバイスから削除されます',
  'deleteFile': 'ファイルを削除',
  'decryptionFailed': '復号化に失敗',
  'unknownError': '不明なエラーが発生しました。',
  'videoPreviewUnavailable': '動画プレビュー不可',
  'videoPreviewMsg': 'セキュアモードでは動画再生が無効です。\n一時ファイルへの復号化はコンテンツを公開します。',
  'audioUnavailable': 'オーディオ再生不可',
  'audioUnavailableMsg': 'セキュアモードではオーディオ再生が無効です。\n一時ファイルへの復号化はコンテンツを公開します。',
  'docPreviewUnavailable': 'ドキュメントプレビュー不可',
  'docPreviewMsg': 'セキュアモードではドキュメントレンダリングが利用できません。\nファイルは金庫内で安全に暗号化されています。',
  'archiveHidden': 'アーカイブ内容は非表示',
  'archiveHiddenMsg': 'アーカイブの内容はプレビューできません。',
  'previewNotAvailable': 'プレビュー不可',
  'previewNotAvailableMsg': 'このファイル形式はプレビューできません。',
  'cannotRenderImage': '画像を表示できません',
  'cannotRenderImageMsg': 'ファイルが破損しているか、サポートされていない形式です。',
  'fileRestoredToDownloads': 'ファイルをダウンロードに復元しました',
  'failedToRestoreFile': 'ファイルの復元に失敗しました',
  'changeTo': '変更先:',
  'modeChangedTo': 'モード変更:',
  'calculator': '電卓',
  'history': '履歴',
  'passwordRecoveryTriggered': 'パスワード回復が開始されました。',
  'searchNotes': 'メモを検索...',
  'noNotesYet': 'メモがありません',
  'tapToCreateNote': '+をタップして最初のメモを作成',
  'noMatchingNotes': '一致するメモなし',
  'tryDifferentSearch': '別の検索語を試してください',
  'justNow': 'たった今',
  'minuteAgo': '分前',
  'minutesAgo': '分前',
  'hourAgo': '時間前',
  'hoursAgo': '時間前',
  'dayAgo': '日前',
  'daysAgo': '日前',
  'monthAgo': 'か月前',
  'monthsAgo': 'か月前',
  'yearAgo': '年前',
  'yearsAgo': '年前',
  'recycleBinEmpty': 'ごみ箱は空です',
  'deletedFilesAppearHere': '削除されたファイルとメモはここに表示されます',
  'emptyRecycleBin': 'ごみ箱を空にしますか？',
  'deleteAll': 'すべて削除',
  'autoDeleteWarning': 'ファイルは60日後に自動削除されます。',
  'permanentlyDeleted': '完全に削除されました',
  'noteRestored': 'メモが復元されました',
  'recycleBinEmptied': 'ごみ箱が空になりました',
  'fileRestoredTo': 'ファイルの復元先:',
  'advertisement': '広告',
  'secureAccessRequired': 'セキュアアクセスが必要',
  'permissionDesc': 'プライベートファイルを安全に保存・保護するために、デバイスのストレージ、カメラ、写真/メディアへのアクセスが必要です。',
  'storageAccess': 'ストレージアクセス',
  'storageAccessDesc': 'セキュア金庫へのファイル読み書き',
  'cameraAccess': 'カメラアクセス',
  'cameraAccessDesc': '金庫に直接写真を撮影',
  'mediaAccess': 'メディアアクセス',
  'mediaAccessDesc': '写真、動画、音声ファイルのインポート',
  'grantPermissions': '権限を付与',
  'permissionsRequired': 'アプリを使用するには権限が必要です。',
  'permissionRequired': '権限が必要',
  'openSettings': '設定を開く',
  'allPermissionsRequired': 'アプリを使用するにはすべての権限が必要です。再試行してください。',
  'enableInDeviceSettings': 'デバイス設定でストレージ、カメラ、写真/メディアの権限を有効にしてください。',
  'themeManager': 'テーママネージャー',
  'themeManagerPremium': 'テーママネージャー (プレミアム)',
  'recycleBinSetting': 'ごみ箱',
  'recycleBinDesc': 'ファイル削除後、自動的にごみ箱に移動',
  'showHighestQuality': '最高画質で画像を表示',
  'slideshowInterval': 'スライドショー間隔',
  'sec': '秒',
  'slideshowTransition': 'スライドショー遷移',
  'slideshowRandomPlay': 'スライドショーランダム再生',
  'shakeClose': 'シェイクで閉じる',
  'shakeClosePremium': 'シェイクで閉じる (プレミアム)',
  'shakeCloseDesc': '端末を振るとホーム画面に戻る',
  'playVideoMode': '動画再生モード',
  'playVideoModeDesc': 'アプリ内蔵の動画プレーヤーで動画を再生',
  'selectEncryptionMode': '暗号化モードを選択',
  'encryptionModeDesc': '暗号化：ファイルの全ビットを暗号化。小さな高セキュリティファイルに適しています。',
  'hiddenModeDesc': '非表示：ファイル名のみ処理。大きな低セキュリティファイルに適しています。',
  'folderRecommendation': '(1つのフォルダに多くのファイルを入れないでください。1000以上のファイルは別のフォルダに入れることをお勧めします。)',
  'premiumRequiredMsg': '{feature}にはプレミアムが必要です。設定 > サブスクリプション管理で有効化してください。',
  'themeSetRestart': 'テーマを{theme}に設定。アプリを再起動してください。',
  'natural': 'ナチュラル',
  'fade': 'フェード',
  'slide': 'スライド',
  'zoom': 'ズーム',
  'alwaysAsk': '常に確認',
  'encryption': '暗号化',
  'lockType': 'ロックタイプ',
  'passwordRecoveryQuestion': 'パスワード回復質問',
  'screenOffAction': '画面オフ時の動作',
  'screenOffActionDesc': '画面ロック後のアプリの状態',
  'tempFileDeletion': '一時ファイル削除時間',
  'tempFileDeletionDesc': 'アプリロック後、復号化された一時ファイルを削除',
  'noAction': 'アクションなし',
  'lockAgain': '再ロック',
  'goToHomeScreen': 'ホーム画面へ',
  'tempFileDeletionExit': 'アプリ終了後、復号化された一時ファイルを削除',
  'intruderSelfie': '侵入者セルフィー',
  'intruderSelfieDesc': '間違ったパスワード入力時に自動撮影',
  'breakInAlert': '侵入アラート',
  'breakInAlertDesc': '間違ったパスワードが複数回入力された時に通知',
  'wrongPasswordAlert': 'パスワードエラーアラート',
  'wrongPasswordAlertDesc': 'アラート発動前の最大誤入力回数',
  'fakeVault': 'フェイク金庫',
  'fakeVaultDesc': '別のPINでアクセスできるおとり金庫を作成。侵入者にフェイクコンテンツを表示',
  'changeFakeVaultPin': 'フェイク金庫PIN変更',
  'current': '現在',
  'setFakeVaultPin': 'フェイク金庫PINを設定',
  'fakeVaultPinDesc': 'メイン金庫PINとは異なるPINを入力してください。このPINが入力されると、フェイクコンテンツのフェイク金庫が表示されます。',
  'fakeVaultPin': 'フェイク金庫PIN',
  'pinMinDigits': 'PINは4桁以上必要です',
  'fakePinMustDiffer': 'フェイクPINはメインPINと異なる必要があります',
  'flipToClose': '裏返して閉じる',
  'flipToCloseDesc': '端末を裏返すとアプリが閉じてホーム画面に戻ります',
  'attempts': '回試行',
  'privateCameraDesc': 'ここで撮影した写真と動画は金庫に直接保存されます。ギャラリーには表示されません。',
  'takePhoto': '写真を撮る',
  'recordVideo': '動画を録画',
  'photoQuality': '写真品質',
  'saveLocation': '保存場所',
  'setDefaultQuality': 'デフォルト撮影品質を設定',
  'chooseSaveFolder': '撮影物を保存する金庫フォルダを選択',
  'low': '低',
  'medium': '中',
  'high': '高',
  'maximum': '最大',
  'capturedSavedTo': '撮影して金庫に保存',
  'failedToSaveCapture': '撮影の保存に失敗',
  'changeCalculatorIcon': '電卓テーマを変更',
  'chooseCalculatorIcon': '電卓テーマを選択',
  'pressEqualsToUnlock': '"="ボタンを押してロック解除',
  'equalsUnlockDesc': 'PINでロック解除を選択した場合、電卓にPINを入力してロック解除できます。PIN入力後"="を押すよう要求できます。',
  'fingerprintUnlock': '指紋ロック解除',
  'fingerprintUnlockPremium': '指紋ロック解除 (プレミアム)',
  'fingerprintUnlockDesc': '電卓から指紋で金庫にアクセス',
  'shortPress': '短押し',
  'longPress': '長押し',
  'fingerprintEnabled': '指紋ロック解除が有効になりました。電卓画面で指紋を使用できます。',
  'changeUnlockPin': 'ロック解除PINを変更',
  'currentPin': '現在のPIN',
  'newPin': '新しいPIN',
  'confirmNewPin': '新しいPINの確認',
  'currentPinIncorrect': '現在のPINが正しくありません',
  'pinsDoNotMatch': 'PINが一致しません',
  'pinChangedSuccessfully': 'PINが正常に変更されました',
  'pin': 'PIN',
  'password': 'パスワード',
  'question': '質問: ',
  'answer': '回答: ',
  'recoveryQuestionDesc': 'セキュリティ質問は将来パスワードを忘れた場合にリセットできます。覚えやすい質問を選んでください。回答を忘れると暗号化データが失われる可能性があります。',
  'recoveryQuestionSaved': '回復質問が保存されました',
  'whereIsBirthplace': '出生地はどこですか？',
  'whatIsPetName': 'ペットの名前は？',
  'whatIsMotherMaidenName': '母親の旧姓は？',
  'whatWasFirstSchool': '最初の学校は？',
  'whatIsFavoriteMovie': 'お気に入りの映画は？',
  'whatCityBornIn': 'どの都市で生まれましたか？',
  'activatePremium': 'プレミアム有効化',
  'activatePremiumQ': 'プレミアム機能を有効化しますか？',
  'premiumUnlockList': '以下がアンロックされます：\n- テーママネージャー\n- シェイクで閉じる\n- 指紋ロック解除\n- 広告なし体験',
  'premiumActive': 'プレミアム有効',
  'upgradeToPremium': 'プレミアムにアップグレード',
  'premiumActiveDesc': 'すべてのプレミアム機能にアクセスできます。',
  'premiumUpgradeDesc': 'テーママネージャー、シェイクで閉じる、指紋ロック解除など、すべての機能をアンロック。',
  'adFreeExperience': '広告なし体験',
  'subscribeNow': '今すぐ登録',
  'restorePurchases': '購入を復元',
  'restoringPurchases': '購入を復元中...',
  'cancelPremium': 'プレミアムキャンセル',
  'cancelPremiumQ': 'プレミアムをキャンセルしますか？',
  'premiumWillBeDisabled': 'プレミアム機能が無効になります。',
  'keep': '維持',
  'premiumActivated': 'プレミアムが正常に有効化されました！',
  'premiumStatusActive': 'プレミアムステータスは有効です',
  'noPurchasesFound': '以前の購入が見つかりません',
  'backUpNow': '今すぐバックアップ',
  'restoreTheBackup': 'バックアップを復元',
  'restoreBackup': 'バックアップを復元',
  'backupPathDesc': '金庫データベースと設定のスナップショットを保存します。ファイルは既に.calcsafe_not_delete/に安全に保存されており、アプリ削除後も保持されます。',
  'restorePathDesc': '以前のバックアップスナップショットから金庫データベースと設定を復元します。',
  'restoreWarning': '現在の金庫データがバックアップで置き換えられます。最後のバックアップ以降に追加されたファイルが失われる可能性があります。\n\n続行しますか？',
  'backupCompleted': 'バックアップが正常に完了しました',
  'noBackupFound': 'バックアップファイルが見つかりません',
  'backupRestoredRestart': 'バックアップが正常に復元されました。アプリを再起動してください。',
  'automaticRetrieval': '自動復元',
  'manualRetrieval': '手動復元',
  'preventingLostFilesHelp': 'ファイル紛失防止ヘルプ',
  'scanningVaultDir': '金庫ディレクトリをスキャン中...',
  'retrieveDesc': '金庫ディレクトリで孤立した暗号化ファイルをスキャンして復元します。\n復元先: 内部ストレージのPrivacySafe/LostFileRestoreフォルダ。',
  'manualRecoveryInstructions': '金庫ファイルの手動復元手順',
  'tipsToAvoidLoss': '金庫ファイルの紛失を避けるヒント',
  'noLostFilesFound': '紛失ファイルは見つかりません。金庫内のすべての暗号化ファイルは正しく追跡されています。',
  'recoveredToFiles': 'ファイルフォルダに復元済み',
  'iAmOldDevice': '旧デバイスです',
  'iAmNewDevice': '新デバイスです',
  'migrationImported': '移行が正常にインポートされました！アプリを再起動してください。',
  'noMigrationFileFound': '移行ファイルが見つかりません。',
  'rateUs': '評価する',
  'privacyPolicy': 'プライバシーポリシー',
  'termsOfService': '利用規約',
  'developedBy': '開発元:  ',
  'rememberMyChoice': '選択を記憶',
  'tips': 'ヒント',
  'chooseOneFolder': 'フォルダを1つ選択してください',
  'newFolder': '新しいフォルダ',
  'scanComplete': 'スキャン完了',
  'scanningOldVersion': '旧バージョンデータをスキャン中...',
  'cacheClearMsg': '{size}のキャッシュデータをクリアしますか？金庫ファイルは削除されません。',
  'cacheCleared': 'キャッシュが正常にクリアされました',
  'memoryCleared': 'メモリが正常にクリアされました',
  'clearMemoryDesc': '復号化された一時ファイルをメモリからクリアしますか？金庫ファイルは影響されません。',
  'captureVideo': '動画を撮影',
  'allFiles': 'すべてのファイル',
  'audios': 'オーディオ',
  'folderCreatedMsg': 'フォルダ「{name}」を作成しました',
  'createSubfolder': 'サブフォルダを作成',
  'subfolderName': 'サブフォルダ名',
  'subfolderAlreadyExists': 'サブフォルダは既に存在します',
  'subfolderCreatedMsg': 'サブフォルダ「{name}」を作成しました',
  'deleteSubfolder': 'サブフォルダを削除しますか？',
  'deleteSubfolderWithFiles': '「{folder}」を削除し、{count}個のファイルをゴミ箱に移動しますか？',
  'deleteEmptySubfolderQ': '空のサブフォルダ「{folder}」を削除しますか？',
  'subfolderDeletedMsg': 'サブフォルダ「{folder}」を削除しました',
  'subfolderDeletedWithFilesMsg': 'サブフォルダ「{folder}」を削除し、{count}個のファイルをゴミ箱に移動しました',
  'subfoldersCount': '{count}個のサブフォルダ',
  'storageUsage': '0.4 GB / 10 GB',
  'calculatorVault': 'CalcSafe',
  'storagePermissionMsg': 'このアプリはストレージ、カメラ、写真/メディアの権限が必要です。',
  'grant': '許可',
  'welcome': 'ようこそ！',
  'setupPasswordDesc': 'パスワード保護を設定してください。\n「次へ」をタップして続行します。',
  'next': '次へ',
  'recoveryQuestionTitle': '復元用の質問',
  'securityQuestionChooseDesc': 'パスワードを忘れた場合に復元できるよう、セキュリティの質問を選択してください。',
  'yourAnswer': '回答',
  'typeYourAnswer': '回答を入力',
  'securityQuestionHelpText': 'セキュリティの質問により、パスワードを忘れた場合にリセットできます。覚えやすい質問を選んでください。',
  'pleaseEnterAnswer': '回答を入力してください。',
  'confirm': '確認',
  'pleaseEnterRecoveryAnswer': '復元用の質問の回答を入力してください。',
  'somePermissionsNotGranted': '一部の権限が許可されていません。再試行してください。',
  'pleaseGrantPermission': 'アプリを使用するには権限を許可してください。',
  'passwordOnlyNumbers': 'パスワードは数字のみ入力できます',
  'setPassword': 'パスワードを設定',
  'setPasswordDesc': '電卓に4〜8桁のパスワードを入力し、「=」を押して確認してください。',
  'confirmPasswordTitle': 'パスワード確認',
  'confirmPasswordDesc': 'パスワードを再入力し、「=」を押して確認してください。',
  'mismatchTitle': '不一致',
  'passwordMismatchDesc': 'パスワードが一致しません。再入力してください。',
  'invalidPasswordTitle': '無効なパスワード',
  'passwordLengthError': 'パスワードは4〜8桁にしてください。',
  'tooManyWrongAttempts': '間違いが多すぎます（{max}回）。写真が撮影されました。',
  'authenticateToUnlock': '金庫のロックを解除するには認証してください',
  'sharingFile': 'ファイルを共有中...',
  'fileUnhiddenRestored': 'ファイルの非表示を解除し、デバイスに復元しました',
  'movedTo': '移動先:',
  'noFiles': 'ファイルなし',
  'unhide': '非表示解除',
  'restoreFileToDevice': 'ファイルをデバイスに復元',
  'move': '移動',
  'moveToAnotherFolder': '別のフォルダに移動',
  'openWith': '外部アプリで開く',
  'openUsingAnotherApp': '別のアプリで開く',
  'openingExternalApp': '外部アプリで開いています...',
  'moveToRecycleBinFileQ': '「{name}」をゴミ箱に移動しますか？',
  'failedUnlockAttempts': '不在中に{count}回のロック解除失敗が検出されました。',
  'lastAttempt': '最後の試行',
};

// ── Simplified Chinese ───────────────────────────────────────────────────
const _zhCN = <String, String>{
  'vault': '保险库',
  'notes': '笔记',
  'recycleBin': '回收站',
  'settings': '设置',
  'about': '关于',
  'yourSecretsGuarded': '守护您的秘密。',
  'general': '通用',
  'safe': '安全',
  'disguiseIcon': '伪装图标',
  'privateCamera': '隐私相机',
  'advanced': '高级',
  'manageSubscriptions': '管理订阅',
  'retrieveLostFiles': '恢复丢失文件',
  'restoreOldVersionData': '恢复旧版本数据',
  'backUp': '备份',
  'deviceMigration': '设备迁移',
  'deviceMigrationWifi': '设备迁移 (WIFI)',
  'changeLanguage': '更改语言',
  'share': '分享',
  'clearCache': '清除缓存',
  'clearMemory': '清除内存',
  'cancel': '取消',
  'delete': '删除',
  'remove': '移除',
  'restore': '恢复',
  'save': '保存',
  'create': '创建',
  'change': '更改',
  'clear': '清除',
  'apply': '应用',
  'ok': '确定',
  'undo': '撤销',
  'edit': '编辑',
  'selectAll': '全选',
  'back': '返回',
  'menu': '菜单',
  'pictures': '图片',
  'videos': '视频',
  'files': '文件',
  'createNewFolder': '创建新文件夹',
  'folderName': '文件夹名称',
  'folderAlreadyExists': '文件夹已存在',
  'deleteFolder': '删除文件夹？',
  'hide': '隐藏',
  'encrypt': '加密',
  'encrypted': '已加密',
  'hidden': '已隐藏',
  'selected': '已选择',
  'removeFiles': '移除文件？',
  'movedToRecycleBin': '已移至回收站',
  'restoreToDevice': '恢复到设备',
  'noFilesIn': '{folder}中没有文件',
  'tapToPickFiles': '点击+选择文件并隐藏或加密',
  'filesUnit': '个文件',
  'of': '/',
  'restoredToDownloads': '已恢复到下载',
  'moveToRecycleBinQ': '将{count}个文件移至回收站？',
  'selectFiles': '选择文件',
  'moveToVault': '移至保险库',
  'noFilesFound': '未找到文件',
  'noMediaFiles': '设备上没有媒体文件',
  'all': '全部',
  'images': '图片',
  'audio': '音频',
  'document': '文档',
  'encrypting': '正在加密',
  'filesWillBeRemoved': '文件将从您的设备中删除',
  'deleteFile': '删除文件',
  'decryptionFailed': '解密失败',
  'unknownError': '发生未知错误。',
  'videoPreviewUnavailable': '无法预览视频',
  'videoPreviewMsg': '安全模式下禁用视频播放。\n解密到临时文件会暴露内容。',
  'audioUnavailable': '无法播放音频',
  'audioUnavailableMsg': '安全模式下禁用音频播放。\n解密到临时文件会暴露内容。',
  'docPreviewUnavailable': '无法预览文档',
  'docPreviewMsg': '安全模式下无法渲染文档。\n文件在保险库中安全加密。',
  'archiveHidden': '压缩包内容已隐藏',
  'archiveHiddenMsg': '无法预览压缩包内容。',
  'previewNotAvailable': '无法预览',
  'previewNotAvailableMsg': '此文件类型无法预览。',
  'cannotRenderImage': '无法显示图片',
  'cannotRenderImageMsg': '文件可能已损坏或格式不受支持。',
  'fileRestoredToDownloads': '文件已恢复到下载',
  'failedToRestoreFile': '恢复文件失败',
  'changeTo': '更改为',
  'modeChangedTo': '模式已更改为',
  'calculator': '计算器',
  'history': '历史',
  'passwordRecoveryTriggered': '已触发密码恢复。',
  'searchNotes': '搜索笔记...',
  'noNotesYet': '暂无笔记',
  'tapToCreateNote': '点击+创建第一条笔记',
  'noMatchingNotes': '无匹配笔记',
  'tryDifferentSearch': '尝试不同的搜索词',
  'justNow': '刚刚',
  'minuteAgo': '分钟前',
  'minutesAgo': '分钟前',
  'hourAgo': '小时前',
  'hoursAgo': '小时前',
  'dayAgo': '天前',
  'daysAgo': '天前',
  'monthAgo': '个月前',
  'monthsAgo': '个月前',
  'yearAgo': '年前',
  'yearsAgo': '年前',
  'recycleBinEmpty': '回收站为空',
  'deletedFilesAppearHere': '已删除的文件和笔记将显示在这里',
  'emptyRecycleBin': '清空回收站？',
  'deleteAll': '全部删除',
  'autoDeleteWarning': '文件将在60天后自动删除。',
  'permanentlyDeleted': '已永久删除',
  'noteRestored': '笔记已恢复',
  'recycleBinEmptied': '回收站已清空',
  'fileRestoredTo': '文件已恢复到',
  'advertisement': '广告',
  'secureAccessRequired': '需要安全访问',
  'permissionDesc': '为安全存储和保护您的私人文件，此应用需要访问设备存储、相机和照片/媒体库。',
  'storageAccess': '存储访问',
  'storageAccessDesc': '读写文件到安全保险库',
  'cameraAccess': '相机访问',
  'cameraAccessDesc': '直接拍照到保险库',
  'mediaAccess': '媒体访问',
  'mediaAccessDesc': '导入照片、视频和音频文件',
  'grantPermissions': '授予权限',
  'permissionsRequired': '使用此应用需要授予权限。',
  'permissionRequired': '需要权限',
  'openSettings': '打开设置',
  'allPermissionsRequired': '必须授予所有权限才能使用此应用。请重试。',
  'enableInDeviceSettings': '请在设备设置中启用存储、相机和照片/媒体权限。',
  'themeManager': '主题管理',
  'themeManagerPremium': '主题管理 (高级版)',
  'recycleBinSetting': '回收站',
  'recycleBinDesc': '文件删除后自动移至回收站',
  'showHighestQuality': '以最高质量显示图片',
  'slideshowInterval': '幻灯片间隔',
  'sec': '秒',
  'slideshowTransition': '幻灯片过渡',
  'slideshowRandomPlay': '幻灯片随机播放',
  'shakeClose': '摇动关闭',
  'shakeClosePremium': '摇动关闭 (高级版)',
  'shakeCloseDesc': '摇动手机返回主屏幕',
  'playVideoMode': '视频播放模式',
  'playVideoModeDesc': '使用应用内置视频播放器打开并播放视频',
  'selectEncryptionMode': '选择加密模式',
  'encryptionModeDesc': '加密：加密文件的所有位，适合小型高安全性文件。',
  'hiddenModeDesc': '隐藏：仅处理文件名，适合大型低安全性文件。',
  'folderRecommendation': '(不建议在一个文件夹中放置太多文件。超过1000个文件建议放在不同文件夹中。)',
  'premiumRequiredMsg': '{feature}需要高级版。前往设置 > 管理订阅以激活。',
  'themeSetRestart': '主题已设置为{theme}。重启应用以生效。',
  'natural': '自然',
  'fade': '淡入淡出',
  'slide': '滑动',
  'zoom': '缩放',
  'alwaysAsk': '始终询问',
  'encryption': '加密',
  'lockType': '锁定类型',
  'passwordRecoveryQuestion': '密码恢复问题',
  'screenOffAction': '屏幕关闭操作',
  'screenOffActionDesc': '屏幕锁定后应用的状态',
  'tempFileDeletion': '临时文件删除时间',
  'tempFileDeletionDesc': '应用锁定后删除已解密的临时文件',
  'noAction': '无操作',
  'lockAgain': '重新锁定',
  'goToHomeScreen': '返回主屏幕',
  'tempFileDeletionExit': '退出应用后删除已解密的临时文件',
  'intruderSelfie': '入侵者自拍',
  'intruderSelfieDesc': '输入错误密码时自动拍照',
  'breakInAlert': '入侵警报',
  'breakInAlertDesc': '多次输入错误密码时发送通知',
  'wrongPasswordAlert': '错误密码警报',
  'wrongPasswordAlertDesc': '触发警报前的最大错误PIN尝试次数',
  'fakeVault': '假保险库',
  'fakeVaultDesc': '创建使用不同PIN访问的诱饵保险库。向入侵者显示假内容',
  'changeFakeVaultPin': '更改假保险库PIN',
  'current': '当前',
  'setFakeVaultPin': '设置假保险库PIN',
  'fakeVaultPinDesc': '输入与主保险库PIN不同的PIN。输入此PIN时将显示包含假内容的假保险库。',
  'fakeVaultPin': '假保险库PIN',
  'pinMinDigits': 'PIN至少需要4位数字',
  'fakePinMustDiffer': '假PIN必须与主PIN不同',
  'flipToClose': '翻转关闭',
  'flipToCloseDesc': '手机翻转朝下时，应用关闭并返回主屏幕',
  'attempts': '次尝试',
  'privateCameraDesc': '此处拍摄的照片和视频直接保存到保险库。它们不会出现在相册中。',
  'takePhoto': '拍照',
  'recordVideo': '录像',
  'photoQuality': '照片质量',
  'saveLocation': '保存位置',
  'setDefaultQuality': '设置默认拍摄质量',
  'chooseSaveFolder': '选择保存拍摄内容的保险库文件夹',
  'low': '低',
  'medium': '中',
  'high': '高',
  'maximum': '最高',
  'capturedSavedTo': '已拍摄并保存到保险库',
  'failedToSaveCapture': '保存拍摄内容失败',
  'changeCalculatorIcon': '更改计算器主题',
  'chooseCalculatorIcon': '选择计算器主题',
  'pressEqualsToUnlock': '按"="按钮解锁',
  'equalsUnlockDesc': '如果您选择使用PIN解锁，可以在计算器中输入PIN来解锁。您可以要求在输入PIN后按"="。',
  'fingerprintUnlock': '指纹解锁',
  'fingerprintUnlockPremium': '指纹解锁 (高级版)',
  'fingerprintUnlockDesc': '通过计算器使用指纹进入保险库',
  'shortPress': '短按',
  'longPress': '长按',
  'fingerprintEnabled': '指纹解锁已启用。您现在可以在计算器屏幕上使用指纹。',
  'changeUnlockPin': '更改解锁PIN',
  'currentPin': '当前PIN',
  'newPin': '新PIN',
  'confirmNewPin': '确认新PIN',
  'currentPinIncorrect': '当前PIN不正确',
  'pinsDoNotMatch': 'PIN不匹配',
  'pinChangedSuccessfully': 'PIN更改成功',
  'pin': 'PIN',
  'password': '密码',
  'question': '问题：',
  'answer': '回答：',
  'recoveryQuestionDesc': '安全问题可以帮助您在忘记密码时重置密码。请选择一个容易记住的问题。一旦忘记答案，您的加密数据可能会丢失。',
  'recoveryQuestionSaved': '恢复问题已保存',
  'whereIsBirthplace': '我的出生地在哪里？',
  'whatIsPetName': '我的宠物叫什么名字？',
  'whatIsMotherMaidenName': '我母亲的娘家姓是什么？',
  'whatWasFirstSchool': '我的第一所学校是什么？',
  'whatIsFavoriteMovie': '我最喜欢的电影是什么？',
  'whatCityBornIn': '我出生在哪个城市？',
  'activatePremium': '激活高级版',
  'activatePremiumQ': '激活高级版功能？',
  'premiumUnlockList': '将解锁：\n- 主题管理\n- 摇动关闭\n- 指纹解锁\n- 无广告体验',
  'premiumActive': '高级版已激活',
  'upgradeToPremium': '升级到高级版',
  'premiumActiveDesc': '您可以使用所有高级版功能。',
  'premiumUpgradeDesc': '解锁所有功能，包括主题管理、摇动关闭、指纹解锁等。',
  'adFreeExperience': '无广告体验',
  'subscribeNow': '立即订阅',
  'restorePurchases': '恢复购买',
  'restoringPurchases': '正在恢复购买...',
  'cancelPremium': '取消高级版',
  'cancelPremiumQ': '取消高级版？',
  'premiumWillBeDisabled': '高级版功能将被禁用。',
  'keep': '保留',
  'premiumActivated': '高级版激活成功！',
  'premiumStatusActive': '高级版状态已激活',
  'noPurchasesFound': '未找到之前的购买',
  'backUpNow': '立即备份',
  'restoreTheBackup': '恢复备份',
  'restoreBackup': '恢复备份',
  'backupPathDesc': '保存保险库数据库和设置的快照。您的文件已安全存储在.calcsafe_not_delete/中，卸载应用后不会丢失。',
  'restorePathDesc': '从之前的备份快照恢复保险库数据库和设置。',
  'restoreWarning': '这将用备份替换您当前的保险库数据。自上次备份以来添加的文件可能会丢失。\n\n您确定要继续吗？',
  'backupCompleted': '备份成功完成',
  'noBackupFound': '未找到备份文件',
  'backupRestoredRestart': '备份恢复成功。请重启应用。',
  'automaticRetrieval': '自动恢复',
  'manualRetrieval': '手动恢复',
  'preventingLostFilesHelp': '防止文件丢失帮助',
  'scanningVaultDir': '正在扫描保险库目录...',
  'retrieveDesc': '扫描保险库目录中的孤立加密文件并恢复。\n恢复路径：内部存储的PrivacySafe/LostFileRestore文件夹。',
  'manualRecoveryInstructions': '手动恢复保险库文件说明',
  'tipsToAvoidLoss': '避免保险库文件丢失的提示',
  'noLostFilesFound': '未找到丢失文件。保险库中的所有加密文件均已正确跟踪。',
  'recoveredToFiles': '已恢复到文件文件夹',
  'iAmOldDevice': '我是旧设备',
  'iAmNewDevice': '我是新设备',
  'migrationImported': '迁移导入成功！请重启应用。',
  'noMigrationFileFound': '未找到迁移文件。',
  'rateUs': '给我们评分',
  'privacyPolicy': '隐私政策',
  'termsOfService': '服务条款',
  'developedBy': '开发者  ',
  'rememberMyChoice': '记住我的选择',
  'tips': '提示',
  'chooseOneFolder': '请选择一个文件夹',
  'newFolder': '新文件夹',
  'scanComplete': '扫描完成',
  'scanningOldVersion': '正在扫描旧版本数据...',
  'cacheClearMsg': '清除{size}缓存数据？保险库文件不会被删除。',
  'cacheCleared': '缓存清除成功',
  'memoryCleared': '内存清除成功',
  'clearMemoryDesc': '清除已解密的临时文件？保险库文件不受影响。',
  'captureVideo': '录制视频',
  'allFiles': '所有文件',
  'audios': '音频',
  'folderCreatedMsg': '文件夹"{name}"已创建',
  'createSubfolder': '创建子文件夹',
  'subfolderName': '子文件夹名称',
  'subfolderAlreadyExists': '子文件夹已存在',
  'subfolderCreatedMsg': '子文件夹"{name}"已创建',
  'deleteSubfolder': '删除子文件夹？',
  'deleteSubfolderWithFiles': '删除"{folder}"并将 {count} 个文件移至回收站？',
  'deleteEmptySubfolderQ': '删除空子文件夹"{folder}"？',
  'subfolderDeletedMsg': '子文件夹"{folder}"已删除',
  'subfolderDeletedWithFilesMsg': '子文件夹"{folder}"已删除，{count} 个文件已移至回收站',
  'subfoldersCount': '{count} 个子文件夹',
  'storageUsage': '0.4 GB / 10 GB',
  'calculatorVault': 'CalcSafe',
  'storagePermissionMsg': '此应用需要存储、相机和照片/媒体权限才能正常运行。',
  'grant': '授予',
  'welcome': '欢迎！',
  'setupPasswordDesc': '请设置密码保护。\n点击下一步继续。',
  'next': '下一步',
  'recoveryQuestionTitle': '恢复问题',
  'securityQuestionChooseDesc': '选择一个安全问题，以便在忘记密码时恢复。',
  'yourAnswer': '你的回答',
  'typeYourAnswer': '输入你的回答',
  'securityQuestionHelpText': '安全问题可以帮助你在忘记密码时重置。请选择一个容易记住的问题。',
  'pleaseEnterAnswer': '请输入回答。',
  'confirm': '确认',
  'pleaseEnterRecoveryAnswer': '请输入恢复问题的回答。',
  'somePermissionsNotGranted': '部分权限未授予，请重试。',
  'pleaseGrantPermission': '请授予权限以使用应用。',
  'passwordOnlyNumbers': '密码只能包含数字',
  'setPassword': '设置密码',
  'setPasswordDesc': '请在计算器中输入4-8位数字密码，按"="确认。',
  'confirmPasswordTitle': '确认密码',
  'confirmPasswordDesc': '请重新输入密码，按"="确认。',
  'mismatchTitle': '不匹配',
  'passwordMismatchDesc': '密码不匹配，请重新输入。',
  'invalidPasswordTitle': '无效密码',
  'passwordLengthError': '密码必须为4-8位数字。',
  'tooManyWrongAttempts': '错误尝试过多（{max}次），已拍照。',
  'authenticateToUnlock': '请验证以解锁保险库',
  'sharingFile': '正在分享文件...',
  'fileUnhiddenRestored': '文件已取消隐藏并恢复到设备',
  'movedTo': '已移动到',
  'noFiles': '没有文件',
  'unhide': '取消隐藏',
  'restoreFileToDevice': '将文件恢复到设备',
  'move': '移动',
  'moveToAnotherFolder': '移动到其他文件夹',
  'openWith': '打开方式',
  'openUsingAnotherApp': '使用其他应用打开',
  'openingExternalApp': '正在使用外部应用打开...',
  'moveToRecycleBinFileQ': '将"{name}"移到回收站？',
  'failedUnlockAttempts': '您不在时检测到{count}次解锁失败。',
  'lastAttempt': '最后一次尝试',
};

// ── Traditional Chinese ──────────────────────────────────────────────────
const _zhTW = <String, String>{
  'vault': '保險庫',
  'notes': '筆記',
  'recycleBin': '資源回收筒',
  'settings': '設定',
  'about': '關於',
  'yourSecretsGuarded': '守護您的秘密。',
  'general': '一般',
  'safe': '安全',
  'disguiseIcon': '偽裝圖示',
  'privateCamera': '隱私相機',
  'advanced': '進階',
  'manageSubscriptions': '管理訂閱',
  'retrieveLostFiles': '恢復遺失檔案',
  'restoreOldVersionData': '恢復舊版本資料',
  'backUp': '備份',
  'deviceMigration': '裝置遷移',
  'deviceMigrationWifi': '裝置遷移 (WIFI)',
  'changeLanguage': '變更語言',
  'share': '分享',
  'clearCache': '清除快取',
  'clearMemory': '清除記憶體',
  'cancel': '取消',
  'delete': '刪除',
  'remove': '移除',
  'restore': '恢復',
  'save': '儲存',
  'create': '建立',
  'change': '變更',
  'clear': '清除',
  'apply': '套用',
  'ok': '確定',
  'undo': '復原',
  'edit': '編輯',
  'selectAll': '全選',
  'back': '返回',
  'menu': '選單',
  'pictures': '圖片',
  'videos': '影片',
  'files': '檔案',
  'createNewFolder': '建立新資料夾',
  'folderName': '資料夾名稱',
  'folderAlreadyExists': '資料夾已存在',
  'deleteFolder': '刪除資料夾？',
  'hide': '隱藏',
  'encrypt': '加密',
  'encrypted': '已加密',
  'hidden': '已隱藏',
  'selected': '已選擇',
  'removeFiles': '移除檔案？',
  'movedToRecycleBin': '已移至資源回收筒',
  'restoreToDevice': '恢復到裝置',
  'noFilesIn': '{folder}中沒有檔案',
  'tapToPickFiles': '點擊+選擇檔案並隱藏或加密',
  'filesUnit': '個檔案',
  'of': '/',
  'selectFiles': '選擇檔案',
  'moveToVault': '移至保險庫',
  'noFilesFound': '未找到檔案',
  'all': '全部',
  'images': '圖片',
  'audio': '音訊',
  'document': '文件',
  'encrypting': '正在加密',
  'deleteFile': '刪除檔案',
  'calculator': '計算機',
  'history': '歷史',
  'searchNotes': '搜尋筆記...',
  'noNotesYet': '暫無筆記',
  'tapToCreateNote': '點擊+建立第一條筆記',
  'justNow': '剛剛',
  'minuteAgo': '分鐘前',
  'minutesAgo': '分鐘前',
  'hourAgo': '小時前',
  'hoursAgo': '小時前',
  'dayAgo': '天前',
  'daysAgo': '天前',
  'monthAgo': '個月前',
  'monthsAgo': '個月前',
  'yearAgo': '年前',
  'yearsAgo': '年前',
  'recycleBinEmpty': '資源回收筒為空',
  'deletedFilesAppearHere': '已刪除的檔案和筆記會顯示在這裡',
  'emptyRecycleBin': '清空資源回收筒？',
  'deleteAll': '全部刪除',
  'autoDeleteWarning': '檔案將在60天後自動刪除。',
  'permanentlyDeleted': '已永久刪除',
  'noteRestored': '筆記已恢復',
  'recycleBinEmptied': '資源回收筒已清空',
  'fileRestoredTo': '檔案已恢復到',
  'advertisement': '廣告',
  'secureAccessRequired': '需要安全存取',
  'permissionDesc': '為安全儲存和保護您的私人檔案，此應用程式需要存取裝置儲存、相機及照片/媒體庫。',
  'enableInDeviceSettings': '請在裝置設定中啟用儲存、相機及照片/媒體權限。',
  'grantPermissions': '授予權限',
  'themeManager': '主題管理',
  'lockType': '鎖定類型',
  'rateUs': '評價我們',
  'privacyPolicy': '隱私政策',
  'termsOfService': '服務條款',
  'developedBy': '開發者  ',
  'cacheCleared': '快取清除成功',
  'memoryCleared': '記憶體清除成功',
  'folderCreatedMsg': '資料夾「{name}」已建立',
  'createSubfolder': '建立子資料夾',
  'subfolderName': '子資料夾名稱',
  'subfolderAlreadyExists': '子資料夾已存在',
  'subfolderCreatedMsg': '子資料夾「{name}」已建立',
  'deleteSubfolder': '刪除子資料夾？',
  'deleteSubfolderWithFiles': '刪除「{folder}」並將 {count} 個檔案移至回收站？',
  'deleteEmptySubfolderQ': '刪除空子資料夾「{folder}」？',
  'subfolderDeletedMsg': '子資料夾「{folder}」已刪除',
  'subfolderDeletedWithFilesMsg': '子資料夾「{folder}」已刪除，{count} 個檔案已移至回收站',
  'subfoldersCount': '{count} 個子資料夾',
  'storageUsage': '0.4 GB / 10 GB',
  'calculatorVault': 'CalcSafe',
  'storagePermissionMsg': '此應用需要儲存、相機及照片/媒體權限才能正常運作。',
  'grant': '授予',
  'welcome': '歡迎！',
  'setupPasswordDesc': '請設定密碼保護。\n點擊下一步繼續。',
  'next': '下一步',
  'recoveryQuestionTitle': '恢復問題',
  'securityQuestionChooseDesc': '選擇一個安全問題，以便在忘記密碼時恢復。',
  'yourAnswer': '你的回答',
  'typeYourAnswer': '輸入你的回答',
  'securityQuestionHelpText': '安全問題可以幫助你在忘記密碼時重設。請選擇一個容易記住的問題。',
  'pleaseEnterAnswer': '請輸入回答。',
  'confirm': '確認',
  'pleaseEnterRecoveryAnswer': '請輸入恢復問題的回答。',
  'somePermissionsNotGranted': '部分權限未授予，請重試。',
  'pleaseGrantPermission': '請授予權限以使用應用。',
  'passwordOnlyNumbers': '密碼只能包含數字',
  'setPassword': '設定密碼',
  'setPasswordDesc': '請在計算器中輸入4-8位數字密碼，按「=」確認。',
  'confirmPasswordTitle': '確認密碼',
  'confirmPasswordDesc': '請重新輸入密碼，按「=」確認。',
  'mismatchTitle': '不匹配',
  'passwordMismatchDesc': '密碼不匹配，請重新輸入。',
  'invalidPasswordTitle': '無效密碼',
  'passwordLengthError': '密碼必須為4-8位數字。',
  'tooManyWrongAttempts': '錯誤嘗試過多（{max}次），已拍照。',
  'authenticateToUnlock': '請驗證以解鎖保險庫',
  'sharingFile': '正在分享檔案...',
  'fileUnhiddenRestored': '檔案已取消隱藏並恢復到裝置',
  'movedTo': '已移動到',
  'noFiles': '沒有檔案',
  'unhide': '取消隱藏',
  'restoreFileToDevice': '將檔案恢復到裝置',
  'move': '移動',
  'moveToAnotherFolder': '移動到其他資料夾',
  'openWith': '開啟方式',
  'openUsingAnotherApp': '使用其他應用開啟',
  'openingExternalApp': '正在使用外部應用開啟...',
  'moveToRecycleBinFileQ': '將「{name}」移到回收站？',
  'failedUnlockAttempts': '您不在時偵測到{count}次解鎖失敗。',
  'lastAttempt': '最後一次嘗試',
};

// ── Spanish ──────────────────────────────────────────────────────────────
const _es = <String, String>{
  'vault': 'Bóveda',
  'notes': 'Notas',
  'recycleBin': 'Papelera',
  'settings': 'Ajustes',
  'about': 'Acerca de',
  'yourSecretsGuarded': 'Tus secretos, protegidos.',
  'general': 'General',
  'safe': 'Seguridad',
  'disguiseIcon': 'Icono disfrazado',
  'privateCamera': 'Cámara Privada',
  'advanced': 'Avanzado',
  'manageSubscriptions': 'Gestionar Suscripciones',
  'retrieveLostFiles': 'Recuperar Archivos Perdidos',
  'restoreOldVersionData': 'Restaurar datos de versión anterior',
  'backUp': 'Copia de seguridad',
  'deviceMigration': 'Migración de Dispositivo',
  'deviceMigrationWifi': 'Migración de Dispositivo (WIFI)',
  'changeLanguage': 'Cambiar Idioma',
  'share': 'Compartir',
  'clearCache': 'Limpiar Caché',
  'clearMemory': 'Limpiar Memoria',
  'cancel': 'CANCELAR',
  'delete': 'ELIMINAR',
  'remove': 'QUITAR',
  'restore': 'Restaurar',
  'save': 'GUARDAR',
  'create': 'CREAR',
  'change': 'CAMBIAR',
  'clear': 'LIMPIAR',
  'apply': 'APLICAR',
  'ok': 'OK',
  'undo': 'DESHACER',
  'edit': 'Editar',
  'selectAll': 'Seleccionar Todo',
  'back': 'Atrás',
  'menu': 'Menú',
  'pictures': 'Imágenes',
  'videos': 'Videos',
  'files': 'Archivos',
  'createNewFolder': 'Crear Nueva Carpeta',
  'folderName': 'Nombre de carpeta',
  'folderAlreadyExists': 'La carpeta ya existe',
  'deleteFolder': '¿Eliminar carpeta?',
  'hide': 'Ocultar',
  'encrypt': 'Cifrar',
  'encrypted': 'Cifrado',
  'hidden': 'Oculto',
  'selected': 'seleccionado(s)',
  'removeFiles': '¿Quitar archivos?',
  'movedToRecycleBin': 'Movido a la Papelera',
  'restoreToDevice': 'Restaurar al Dispositivo',
  'noFilesIn': 'No hay archivos en {folder}',
  'tapToPickFiles': 'Toca + para elegir archivos y ocultarlos o cifrarlos',
  'filesUnit': 'archivo(s)',
  'of': 'de',
  'selectFiles': 'Seleccionar Archivos',
  'moveToVault': 'Mover a la Bóveda',
  'noFilesFound': 'No se encontraron archivos',
  'all': 'Todo',
  'images': 'Imágenes',
  'audio': 'Audio',
  'document': 'Documento',
  'encrypting': 'Cifrando',
  'deleteFile': 'Eliminar Archivo',
  'calculator': 'Calculadora',
  'history': 'Historial',
  'searchNotes': 'Buscar notas...',
  'noNotesYet': 'Sin notas aún',
  'tapToCreateNote': 'Toca + para crear tu primera nota',
  'justNow': 'Ahora mismo',
  'minuteAgo': 'minuto atrás',
  'minutesAgo': 'minutos atrás',
  'hourAgo': 'hora atrás',
  'hoursAgo': 'horas atrás',
  'dayAgo': 'día atrás',
  'daysAgo': 'días atrás',
  'monthAgo': 'mes atrás',
  'monthsAgo': 'meses atrás',
  'yearAgo': 'año atrás',
  'yearsAgo': 'años atrás',
  'recycleBinEmpty': 'La Papelera está vacía',
  'deletedFilesAppearHere': 'Los archivos y notas eliminados aparecerán aquí',
  'emptyRecycleBin': '¿Vaciar Papelera?',
  'deleteAll': 'Eliminar Todo',
  'autoDeleteWarning': 'Los archivos se eliminarán automáticamente después de 60 días.',
  'permanentlyDeleted': 'Eliminado permanentemente',
  'secureAccessRequired': 'Acceso Seguro Requerido',
  'permissionDesc': 'Para almacenar y proteger sus archivos privados de forma segura, esta aplicación necesita acceso al almacenamiento, la cámara y la biblioteca de fotos/medios del dispositivo.',
  'enableInDeviceSettings': 'Los permisos de almacenamiento, cámara y fotos/medios son necesarios para usar esta aplicación. Actívelos en la configuración del dispositivo.',
  'grantPermissions': 'Conceder Permisos',
  'lockType': 'Tipo de Bloqueo',
  'themeManager': 'Gestor de Temas',
  'takePhoto': 'Tomar Foto',
  'recordVideo': 'Grabar Video',
  'rateUs': 'Califícanos',
  'privacyPolicy': 'Política de Privacidad',
  'termsOfService': 'Términos de Servicio',
  'developedBy': 'Desarrollado por  ',
  'cacheCleared': 'Caché limpiado correctamente',
  'memoryCleared': 'Memoria limpiada correctamente',
  'folderCreatedMsg': 'Carpeta "{name}" creada',
  'createSubfolder': 'Crear Subcarpeta',
  'subfolderName': 'Nombre de subcarpeta',
  'subfolderAlreadyExists': 'La subcarpeta ya existe',
  'subfolderCreatedMsg': 'Subcarpeta "{name}" creada',
  'deleteSubfolder': '¿Eliminar subcarpeta?',
  'deleteSubfolderWithFiles': '¿Eliminar "{folder}" y mover {count} archivo(s) a la Papelera?',
  'deleteEmptySubfolderQ': '¿Eliminar subcarpeta vacía "{folder}"?',
  'subfolderDeletedMsg': 'Subcarpeta "{folder}" eliminada',
  'subfolderDeletedWithFilesMsg': 'Subcarpeta "{folder}" eliminada, {count} archivo(s) movido(s) a la Papelera',
  'subfoldersCount': '{count} subcarpeta(s)',
  'storageUsage': '0.4 GB / 10 GB',
  'calculatorVault': 'CalcSafe',
  'storagePermissionMsg': 'Esta aplicación requiere permisos de almacenamiento, cámara y fotos/medios para funcionar.',
  'grant': 'Conceder',
  'welcome': '¡Bienvenido!',
  'setupPasswordDesc': 'Configure la protección con contraseña.\nToque Siguiente para continuar.',
  'next': 'Siguiente',
  'recoveryQuestionTitle': 'Pregunta de recuperación',
  'securityQuestionChooseDesc': 'Elija una pregunta de seguridad para recuperar su contraseña si la olvida.',
  'yourAnswer': 'Su respuesta',
  'typeYourAnswer': 'Escriba su respuesta',
  'securityQuestionHelpText': 'La pregunta de seguridad le permite restablecer su contraseña si la olvida. Elija una pregunta fácil de recordar.',
  'pleaseEnterAnswer': 'Ingrese una respuesta.',
  'confirm': 'Confirmar',
  'pleaseEnterRecoveryAnswer': 'Ingrese una respuesta a la pregunta de recuperación.',
  'somePermissionsNotGranted': 'Algunos permisos no fueron concedidos. Intente de nuevo.',
  'pleaseGrantPermission': 'Conceda permisos para usar la aplicación.',
  'passwordOnlyNumbers': 'La contraseña solo puede contener números',
  'setPassword': 'Establecer contraseña',
  'setPasswordDesc': 'Ingrese una contraseña de 4–8 dígitos en la calculadora y presione "=" para confirmar.',
  'confirmPasswordTitle': 'Confirmar contraseña',
  'confirmPasswordDesc': 'Vuelva a ingresar su contraseña y presione "=" para confirmar.',
  'mismatchTitle': 'No coinciden',
  'passwordMismatchDesc': 'Las contraseñas no coinciden. Vuelva a ingresar.',
  'invalidPasswordTitle': 'Contraseña inválida',
  'passwordLengthError': 'La contraseña debe tener 4–8 dígitos.',
  'tooManyWrongAttempts': 'Demasiados intentos fallidos ({max}). Selfie capturado.',
  'authenticateToUnlock': 'Autentíquese para desbloquear',
  'sharingFile': 'Compartiendo archivo...',
  'fileUnhiddenRestored': 'Archivo visible y restaurado al dispositivo',
  'movedTo': 'Movido a',
  'noFiles': 'Sin archivos',
  'unhide': 'Mostrar',
  'restoreFileToDevice': 'Restaurar archivo al dispositivo',
  'move': 'Mover',
  'moveToAnotherFolder': 'Mover a otra carpeta',
  'openWith': 'Abrir con',
  'openUsingAnotherApp': 'Abrir con otra aplicación',
  'openingExternalApp': 'Abriendo con aplicación externa...',
  'moveToRecycleBinFileQ': '¿Mover "{name}" a la papelera?',
  'failedUnlockAttempts': 'Se detectaron {count} intento(s) fallidos mientras estaba ausente.',
  'lastAttempt': 'Último intento',
};

// ── Arabic ───────────────────────────────────────────────────────────────
const _ar = <String, String>{
  'vault': 'الخزنة',
  'notes': 'ملاحظات',
  'recycleBin': 'سلة المحذوفات',
  'settings': 'الإعدادات',
  'about': 'حول',
  'yourSecretsGuarded': 'أسرارك محمية.',
  'general': 'عام',
  'safe': 'الأمان',
  'disguiseIcon': 'أيقونة مُقنَّعة',
  'privateCamera': 'كاميرا خاصة',
  'advanced': 'متقدم',
  'manageSubscriptions': 'إدارة الاشتراكات',
  'retrieveLostFiles': 'استرجاع الملفات المفقودة',
  'restoreOldVersionData': 'استعادة بيانات الإصدار القديم',
  'backUp': 'نسخ احتياطي',
  'deviceMigration': 'نقل الجهاز',
  'deviceMigrationWifi': 'نقل الجهاز (واي فاي)',
  'changeLanguage': 'تغيير اللغة',
  'share': 'مشاركة',
  'clearCache': 'مسح ذاكرة التخزين المؤقت',
  'clearMemory': 'مسح الذاكرة',
  'cancel': 'إلغاء',
  'delete': 'حذف',
  'remove': 'إزالة',
  'restore': 'استعادة',
  'save': 'حفظ',
  'create': 'إنشاء',
  'change': 'تغيير',
  'clear': 'مسح',
  'apply': 'تطبيق',
  'ok': 'موافق',
  'undo': 'تراجع',
  'edit': 'تعديل',
  'selectAll': 'تحديد الكل',
  'back': 'رجوع',
  'menu': 'القائمة',
  'pictures': 'صور',
  'videos': 'فيديوهات',
  'files': 'ملفات',
  'createNewFolder': 'إنشاء مجلد جديد',
  'folderName': 'اسم المجلد',
  'folderAlreadyExists': 'المجلد موجود بالفعل',
  'deleteFolder': 'حذف المجلد؟',
  'hide': 'إخفاء',
  'encrypt': 'تشفير',
  'encrypted': 'مشفر',
  'hidden': 'مخفي',
  'selected': 'محدد',
  'selectFiles': 'تحديد الملفات',
  'moveToVault': 'نقل إلى الخزنة',
  'noFilesFound': 'لا توجد ملفات',
  'all': 'الكل',
  'images': 'صور',
  'audio': 'صوت',
  'document': 'مستند',
  'calculator': 'آلة حاسبة',
  'history': 'السجل',
  'searchNotes': 'البحث في الملاحظات...',
  'noNotesYet': 'لا توجد ملاحظات',
  'tapToCreateNote': 'اضغط + لإنشاء أول ملاحظة',
  'justNow': 'الآن',
  'minuteAgo': 'دقيقة مضت',
  'minutesAgo': 'دقائق مضت',
  'hourAgo': 'ساعة مضت',
  'hoursAgo': 'ساعات مضت',
  'dayAgo': 'يوم مضى',
  'daysAgo': 'أيام مضت',
  'recycleBinEmpty': 'سلة المحذوفات فارغة',
  'emptyRecycleBin': 'إفراغ سلة المحذوفات؟',
  'deleteAll': 'حذف الكل',
  'secureAccessRequired': 'مطلوب وصول آمن',
  'permissionDesc': 'لتخزين ملفاتك الخاصة وحمايتها بشكل آمن، يحتاج هذا التطبيق إلى الوصول إلى تخزين الجهاز والكاميرا ومكتبة الصور/الوسائط.',
  'enableInDeviceSettings': 'أذونات التخزين والكاميرا والصور/الوسائط مطلوبة لاستخدام هذا التطبيق. يرجى تفعيلها في إعدادات الجهاز.',
  'grantPermissions': 'منح الأذونات',
  'lockType': 'نوع القفل',
  'themeManager': 'مدير السمات',
  'takePhoto': 'التقاط صورة',
  'recordVideo': 'تسجيل فيديو',
  'rateUs': 'قيمنا',
  'privacyPolicy': 'سياسة الخصوصية',
  'termsOfService': 'شروط الخدمة',
  'developedBy': 'تم التطوير بواسطة  ',
  'cacheCleared': 'تم مسح ذاكرة التخزين المؤقت بنجاح',
  'memoryCleared': 'تم مسح الذاكرة بنجاح',
  'folderCreatedMsg': 'تم إنشاء المجلد "{name}"',
  'createSubfolder': 'إنشاء مجلد فرعي',
  'subfolderName': 'اسم المجلد الفرعي',
  'subfolderAlreadyExists': 'المجلد الفرعي موجود بالفعل',
  'subfolderCreatedMsg': 'تم إنشاء المجلد الفرعي "{name}"',
  'deleteSubfolder': 'حذف المجلد الفرعي؟',
  'deleteSubfolderWithFiles': 'حذف "{folder}" ونقل {count} ملف(ات) إلى سلة المحذوفات؟',
  'deleteEmptySubfolderQ': 'حذف المجلد الفرعي الفارغ "{folder}"؟',
  'subfolderDeletedMsg': 'تم حذف المجلد الفرعي "{folder}"',
  'subfolderDeletedWithFilesMsg': 'تم حذف المجلد الفرعي "{folder}"، تم نقل {count} ملف(ات) إلى سلة المحذوفات',
  'subfoldersCount': '{count} مجلد(ات) فرعية',
  'storageUsage': '0.4 جيجابايت / 10 جيجابايت',
  'calculatorVault': 'CalcSafe',
  'storagePermissionMsg': 'يحتاج التطبيق إلى أذونات التخزين والكاميرا والصور/الوسائط للعمل بشكل صحيح.',
  'grant': 'منح',
  'welcome': '!مرحباً',
  'setupPasswordDesc': 'يرجى إعداد حماية كلمة المرور.\nاضغط التالي للمتابعة.',
  'next': 'التالي',
  'recoveryQuestionTitle': 'سؤال الاسترداد',
  'securityQuestionChooseDesc': 'اختر سؤال أمان لاسترداد كلمة المرور إذا نسيتها.',
  'yourAnswer': 'إجابتك',
  'typeYourAnswer': 'اكتب إجابتك',
  'securityQuestionHelpText': 'سؤال الأمان يتيح لك إعادة تعيين كلمة المرور إذا نسيتها. اختر سؤالاً يسهل تذكره.',
  'pleaseEnterAnswer': 'يرجى إدخال إجابة.',
  'confirm': 'تأكيد',
  'pleaseEnterRecoveryAnswer': 'يرجى إدخال إجابة لسؤال الاسترداد.',
  'somePermissionsNotGranted': 'لم يتم منح بعض الأذونات. يرجى المحاولة مرة أخرى.',
  'pleaseGrantPermission': 'يرجى منح الإذن لاستخدام التطبيق.',
  'passwordOnlyNumbers': 'كلمة المرور يمكن أن تحتوي على أرقام فقط',
  'setPassword': 'تعيين كلمة المرور',
  'setPasswordDesc': 'أدخل كلمة مرور من 4-8 أرقام في الآلة الحاسبة واضغط "=" للتأكيد.',
  'confirmPasswordTitle': 'تأكيد كلمة المرور',
  'confirmPasswordDesc': 'أعد إدخال كلمة المرور واضغط "=" للتأكيد.',
  'mismatchTitle': 'عدم تطابق',
  'passwordMismatchDesc': 'كلمات المرور غير متطابقة. أعد الإدخال.',
  'invalidPasswordTitle': 'كلمة مرور غير صالحة',
  'passwordLengthError': 'كلمة المرور يجب أن تكون 4-8 أرقام.',
  'tooManyWrongAttempts': 'محاولات خاطئة كثيرة ({max}). تم التقاط صورة.',
  'authenticateToUnlock': 'قم بالمصادقة لفتح الخزنة',
  'sharingFile': '...جارٍ مشاركة الملف',
  'fileUnhiddenRestored': 'تم إظهار الملف واستعادته إلى الجهاز',
  'movedTo': 'تم النقل إلى',
  'noFiles': 'لا توجد ملفات',
  'unhide': 'إظهار',
  'restoreFileToDevice': 'استعادة الملف إلى الجهاز',
  'move': 'نقل',
  'moveToAnotherFolder': 'نقل إلى مجلد آخر',
  'openWith': 'فتح بواسطة',
  'openUsingAnotherApp': 'فتح باستخدام تطبيق آخر',
  'openingExternalApp': '...جارٍ الفتح بتطبيق خارجي',
  'moveToRecycleBinFileQ': 'نقل "{name}" إلى سلة المحذوفات؟',
  'failedUnlockAttempts': 'تم اكتشاف {count} محاولة فتح فاشلة أثناء غيابك.',
  'lastAttempt': 'آخر محاولة',
};

// ── Russian ──────────────────────────────────────────────────────────────
const _ru = <String, String>{
  'vault': 'Хранилище',
  'notes': 'Заметки',
  'recycleBin': 'Корзина',
  'settings': 'Настройки',
  'about': 'О приложении',
  'yourSecretsGuarded': 'Ваши секреты под защитой.',
  'general': 'Общие',
  'safe': 'Безопасность',
  'disguiseIcon': 'Маскировка иконки',
  'privateCamera': 'Приватная камера',
  'advanced': 'Расширенные',
  'manageSubscriptions': 'Управление подписками',
  'retrieveLostFiles': 'Восстановить потерянные файлы',
  'restoreOldVersionData': 'Восстановить данные старой версии',
  'backUp': 'Резервное копирование',
  'deviceMigration': 'Перенос устройства',
  'deviceMigrationWifi': 'Перенос устройства (WIFI)',
  'changeLanguage': 'Изменить язык',
  'share': 'Поделиться',
  'clearCache': 'Очистить кэш',
  'clearMemory': 'Очистить память',
  'cancel': 'ОТМЕНА',
  'delete': 'УДАЛИТЬ',
  'remove': 'УБРАТЬ',
  'restore': 'Восстановить',
  'save': 'СОХРАНИТЬ',
  'create': 'СОЗДАТЬ',
  'change': 'ИЗМЕНИТЬ',
  'clear': 'ОЧИСТИТЬ',
  'apply': 'ПРИМЕНИТЬ',
  'ok': 'ОК',
  'undo': 'ОТМЕНИТЬ',
  'edit': 'Редактировать',
  'selectAll': 'Выбрать все',
  'back': 'Назад',
  'menu': 'Меню',
  'pictures': 'Изображения',
  'videos': 'Видео',
  'files': 'Файлы',
  'createNewFolder': 'Создать новую папку',
  'folderName': 'Имя папки',
  'folderAlreadyExists': 'Папка уже существует',
  'deleteFolder': 'Удалить папку?',
  'hide': 'Скрыть',
  'encrypt': 'Зашифровать',
  'encrypted': 'Зашифровано',
  'hidden': 'Скрыто',
  'selected': 'выбрано',
  'selectFiles': 'Выбрать файлы',
  'moveToVault': 'Переместить в хранилище',
  'noFilesFound': 'Файлы не найдены',
  'all': 'Все',
  'images': 'Изображения',
  'audio': 'Аудио',
  'document': 'Документ',
  'calculator': 'Калькулятор',
  'history': 'История',
  'searchNotes': 'Поиск заметок...',
  'noNotesYet': 'Заметок пока нет',
  'tapToCreateNote': 'Нажмите + чтобы создать первую заметку',
  'justNow': 'Только что',
  'minuteAgo': 'минуту назад',
  'minutesAgo': 'минут назад',
  'hourAgo': 'час назад',
  'hoursAgo': 'часов назад',
  'dayAgo': 'день назад',
  'daysAgo': 'дней назад',
  'recycleBinEmpty': 'Корзина пуста',
  'emptyRecycleBin': 'Очистить корзину?',
  'deleteAll': 'Удалить все',
  'secureAccessRequired': 'Требуется безопасный доступ',
  'permissionDesc': 'Для безопасного хранения и защиты ваших личных файлов приложению необходим доступ к хранилищу устройства, камере и библиотеке фото/медиа.',
  'enableInDeviceSettings': 'Для использования приложения необходимы разрешения на хранилище, камеру и фото/медиа. Включите их в настройках устройства.',
  'grantPermissions': 'Предоставить разрешения',
  'lockType': 'Тип блокировки',
  'themeManager': 'Менеджер тем',
  'takePhoto': 'Сделать фото',
  'recordVideo': 'Записать видео',
  'rateUs': 'Оценить',
  'privacyPolicy': 'Политика конфиденциальности',
  'termsOfService': 'Условия использования',
  'developedBy': 'Разработано  ',
  'cacheCleared': 'Кэш успешно очищен',
  'memoryCleared': 'Память успешно очищена',
  'folderCreatedMsg': 'Папка "{name}" создана',
  'createSubfolder': 'Создать подпапку',
  'subfolderName': 'Имя подпапки',
  'subfolderAlreadyExists': 'Подпапка уже существует',
  'subfolderCreatedMsg': 'Подпапка "{name}" создана',
  'deleteSubfolder': 'Удалить подпапку?',
  'deleteSubfolderWithFiles': 'Удалить "{folder}" и переместить {count} файл(ов) в Корзину?',
  'deleteEmptySubfolderQ': 'Удалить пустую подпапку "{folder}"?',
  'subfolderDeletedMsg': 'Подпапка "{folder}" удалена',
  'subfolderDeletedWithFilesMsg': 'Подпапка "{folder}" удалена, {count} файл(ов) перемещено в Корзину',
  'subfoldersCount': '{count} подпапка(и)',
  'storageUsage': '0.4 ГБ / 10 ГБ',
  'calculatorVault': 'CalcSafe',
  'storagePermissionMsg': 'Приложению необходимы разрешения на хранилище, камеру и фото/медиа для работы.',
  'grant': 'Разрешить',
  'welcome': 'Добро пожаловать!',
  'setupPasswordDesc': 'Настройте защиту паролем.\nНажмите Далее для продолжения.',
  'next': 'Далее',
  'recoveryQuestionTitle': 'Вопрос для восстановления',
  'securityQuestionChooseDesc': 'Выберите секретный вопрос для восстановления пароля.',
  'yourAnswer': 'Ваш ответ',
  'typeYourAnswer': 'Введите ответ',
  'securityQuestionHelpText': 'Секретный вопрос поможет сбросить пароль, если вы его забудете. Выберите вопрос, который легко запомнить.',
  'pleaseEnterAnswer': 'Введите ответ.',
  'confirm': 'Подтвердить',
  'pleaseEnterRecoveryAnswer': 'Введите ответ на вопрос для восстановления.',
  'somePermissionsNotGranted': 'Некоторые разрешения не предоставлены. Попробуйте снова.',
  'pleaseGrantPermission': 'Предоставьте разрешения для использования приложения.',
  'passwordOnlyNumbers': 'Пароль может содержать только цифры',
  'setPassword': 'Установить пароль',
  'setPasswordDesc': 'Введите пароль из 4–8 цифр в калькулятор и нажмите "=" для подтверждения.',
  'confirmPasswordTitle': 'Подтвердите пароль',
  'confirmPasswordDesc': 'Введите пароль повторно и нажмите "=" для подтверждения.',
  'mismatchTitle': 'Не совпадает',
  'passwordMismatchDesc': 'Пароли не совпадают. Введите снова.',
  'invalidPasswordTitle': 'Неверный пароль',
  'passwordLengthError': 'Пароль должен быть 4–8 цифр.',
  'tooManyWrongAttempts': 'Слишком много неверных попыток ({max}). Селфи сделано.',
  'authenticateToUnlock': 'Аутентифицируйтесь для разблокировки',
  'sharingFile': 'Отправка файла...',
  'fileUnhiddenRestored': 'Файл показан и восстановлен на устройство',
  'movedTo': 'Перемещено в',
  'noFiles': 'Нет файлов',
  'unhide': 'Показать',
  'restoreFileToDevice': 'Восстановить файл на устройство',
  'move': 'Переместить',
  'moveToAnotherFolder': 'Переместить в другую папку',
  'openWith': 'Открыть с помощью',
  'openUsingAnotherApp': 'Открыть другим приложением',
  'openingExternalApp': 'Открытие внешним приложением...',
  'moveToRecycleBinFileQ': 'Переместить "{name}" в корзину?',
  'failedUnlockAttempts': 'Обнаружено {count} неудачных попыток разблокировки в ваше отсутствие.',
  'lastAttempt': 'Последняя попытка',
};

// ── Portuguese ───────────────────────────────────────────────────────────
const _pt = <String, String>{
  'vault': 'Cofre',
  'notes': 'Notas',
  'recycleBin': 'Lixeira',
  'settings': 'Configurações',
  'about': 'Sobre',
  'yourSecretsGuarded': 'Seus segredos, protegidos.',
  'general': 'Geral',
  'safe': 'Segurança',
  'disguiseIcon': 'Ícone disfarçado',
  'privateCamera': 'Câmera Privada',
  'advanced': 'Avançado',
  'manageSubscriptions': 'Gerenciar Assinaturas',
  'changeLanguage': 'Alterar Idioma',
  'share': 'Compartilhar',
  'clearCache': 'Limpar Cache',
  'clearMemory': 'Limpar Memória',
  'cancel': 'CANCELAR',
  'delete': 'EXCLUIR',
  'restore': 'Restaurar',
  'save': 'SALVAR',
  'create': 'CRIAR',
  'ok': 'OK',
  'edit': 'Editar',
  'selectAll': 'Selecionar Tudo',
  'pictures': 'Imagens',
  'videos': 'Vídeos',
  'files': 'Arquivos',
  'createNewFolder': 'Criar Nova Pasta',
  'folderName': 'Nome da pasta',
  'calculator': 'Calculadora',
  'searchNotes': 'Pesquisar notas...',
  'noNotesYet': 'Sem notas ainda',
  'justNow': 'Agora mesmo',
  'rateUs': 'Avalie-nos',
  'privacyPolicy': 'Política de Privacidade',
  'termsOfService': 'Termos de Serviço',
  'developedBy': 'Desenvolvido por  ',
  'cacheCleared': 'Cache limpo com sucesso',
  'memoryCleared': 'Memória limpa com sucesso',
  'folderCreatedMsg': 'Pasta "{name}" criada',
  'createSubfolder': 'Criar Subpasta',
  'subfolderName': 'Nome da subpasta',
  'subfolderAlreadyExists': 'A subpasta já existe',
  'subfolderCreatedMsg': 'Subpasta "{name}" criada',
  'deleteSubfolder': 'Excluir subpasta?',
  'deleteSubfolderWithFiles': 'Excluir "{folder}" e mover {count} arquivo(s) para a Lixeira?',
  'deleteEmptySubfolderQ': 'Excluir subpasta vazia "{folder}"?',
  'subfolderDeletedMsg': 'Subpasta "{folder}" excluída',
  'subfolderDeletedWithFilesMsg': 'Subpasta "{folder}" excluída, {count} arquivo(s) movido(s) para a Lixeira',
  'subfoldersCount': '{count} subpasta(s)',
  'calculatorVault': 'CalcSafe',
  'permissionDesc': 'Para armazenar e proteger seus arquivos privados com segurança, este app precisa de acesso ao armazenamento do dispositivo, à câmera e à biblioteca de fotos/mídia.',
  'enableInDeviceSettings': 'As permissões de armazenamento, câmera e fotos/mídia são necessárias para usar este app. Ative-as nas configurações do dispositivo.',
  'storagePermissionMsg': 'Este app precisa de permissões de armazenamento, câmera e fotos/mídia para funcionar.',
  'grant': 'Conceder',
  'welcome': 'Bem-vindo!',
  'setupPasswordDesc': 'Configure a proteção por senha.\nToque em Próximo para continuar.',
  'next': 'Próximo',
  'recoveryQuestionTitle': 'Pergunta de recuperação',
  'securityQuestionChooseDesc': 'Escolha uma pergunta de segurança para recuperar sua senha.',
  'yourAnswer': 'Sua resposta',
  'typeYourAnswer': 'Digite sua resposta',
  'securityQuestionHelpText': 'A pergunta de segurança permite redefinir sua senha. Escolha uma pergunta fácil de lembrar.',
  'pleaseEnterAnswer': 'Digite uma resposta.',
  'confirm': 'Confirmar',
  'pleaseEnterRecoveryAnswer': 'Digite uma resposta para a pergunta de recuperação.',
  'somePermissionsNotGranted': 'Algumas permissões não foram concedidas. Tente novamente.',
  'pleaseGrantPermission': 'Conceda permissões para usar o app.',
  'passwordOnlyNumbers': 'A senha só pode conter números',
  'setPassword': 'Definir senha',
  'setPasswordDesc': 'Digite uma senha de 4–8 dígitos na calculadora e pressione "=" para confirmar.',
  'confirmPasswordTitle': 'Confirmar senha',
  'confirmPasswordDesc': 'Digite a senha novamente e pressione "=" para confirmar.',
  'mismatchTitle': 'Não corresponde',
  'passwordMismatchDesc': 'As senhas não correspondem. Digite novamente.',
  'invalidPasswordTitle': 'Senha inválida',
  'passwordLengthError': 'A senha deve ter 4–8 dígitos.',
  'tooManyWrongAttempts': 'Muitas tentativas erradas ({max}). Selfie capturada.',
  'authenticateToUnlock': 'Autentique-se para desbloquear',
  'sharingFile': 'Compartilhando arquivo...',
  'fileUnhiddenRestored': 'Arquivo exibido e restaurado ao dispositivo',
  'movedTo': 'Movido para',
  'noFiles': 'Sem arquivos',
  'unhide': 'Exibir',
  'restoreFileToDevice': 'Restaurar arquivo ao dispositivo',
  'move': 'Mover',
  'moveToAnotherFolder': 'Mover para outra pasta',
  'openWith': 'Abrir com',
  'openUsingAnotherApp': 'Abrir com outro app',
  'openingExternalApp': 'Abrindo com app externo...',
  'moveToRecycleBinFileQ': 'Mover "{name}" para a lixeira?',
  'failedUnlockAttempts': '{count} tentativa(s) de desbloqueio falhada(s) detectada(s) em sua ausência.',
  'lastAttempt': 'Última tentativa',
};

// ── French ───────────────────────────────────────────────────────────────
const _fr = <String, String>{
  'vault': 'Coffre-fort',
  'notes': 'Notes',
  'recycleBin': 'Corbeille',
  'settings': 'Paramètres',
  'about': 'À propos',
  'yourSecretsGuarded': 'Vos secrets, protégés.',
  'general': 'Général',
  'safe': 'Sécurité',
  'disguiseIcon': 'Icône déguisée',
  'privateCamera': 'Caméra Privée',
  'advanced': 'Avancé',
  'manageSubscriptions': 'Gérer les Abonnements',
  'changeLanguage': 'Changer de Langue',
  'share': 'Partager',
  'clearCache': 'Vider le Cache',
  'clearMemory': 'Vider la Mémoire',
  'cancel': 'ANNULER',
  'delete': 'SUPPRIMER',
  'restore': 'Restaurer',
  'save': 'ENREGISTRER',
  'create': 'CRÉER',
  'ok': 'OK',
  'edit': 'Modifier',
  'selectAll': 'Tout Sélectionner',
  'pictures': 'Images',
  'videos': 'Vidéos',
  'files': 'Fichiers',
  'createNewFolder': 'Créer un Nouveau Dossier',
  'folderName': 'Nom du dossier',
  'calculator': 'Calculatrice',
  'searchNotes': 'Rechercher des notes...',
  'noNotesYet': 'Pas encore de notes',
  'justNow': 'À l\'instant',
  'rateUs': 'Évaluez-nous',
  'privacyPolicy': 'Politique de Confidentialité',
  'termsOfService': 'Conditions d\'Utilisation',
  'developedBy': 'Développé par  ',
  'cacheCleared': 'Cache vidé avec succès',
  'memoryCleared': 'Mémoire vidée avec succès',
  'folderCreatedMsg': 'Dossier "{name}" créé',
  'createSubfolder': 'Créer un sous-dossier',
  'subfolderName': 'Nom du sous-dossier',
  'subfolderAlreadyExists': 'Le sous-dossier existe déjà',
  'subfolderCreatedMsg': 'Sous-dossier "{name}" créé',
  'deleteSubfolder': 'Supprimer le sous-dossier ?',
  'deleteSubfolderWithFiles': 'Supprimer "{folder}" et déplacer {count} fichier(s) vers la Corbeille ?',
  'deleteEmptySubfolderQ': 'Supprimer le sous-dossier vide "{folder}" ?',
  'subfolderDeletedMsg': 'Sous-dossier "{folder}" supprimé',
  'subfolderDeletedWithFilesMsg': 'Sous-dossier "{folder}" supprimé, {count} fichier(s) déplacé(s) vers la Corbeille',
  'subfoldersCount': '{count} sous-dossier(s)',
  'calculatorVault': 'CalcSafe',
  'permissionDesc': "Pour stocker et protéger vos fichiers privés en toute sécurité, cette application a besoin d'accéder au stockage de l'appareil, à l'appareil photo et à la bibliothèque de photos/médias.",
  'enableInDeviceSettings': "Les autorisations de stockage, d'appareil photo et de photos/médias sont requises pour utiliser cette application. Veuillez les activer dans les paramètres de l'appareil.",
  'storagePermissionMsg': "Cette application nécessite les autorisations de stockage, d'appareil photo et de photos/médias pour fonctionner.",
  'grant': 'Accorder',
  'welcome': 'Bienvenue !',
  'setupPasswordDesc': 'Configurez la protection par mot de passe.\nAppuyez sur Suivant pour continuer.',
  'next': 'Suivant',
  'recoveryQuestionTitle': 'Question de récupération',
  'securityQuestionChooseDesc': 'Choisissez une question de sécurité pour récupérer votre mot de passe.',
  'yourAnswer': 'Votre réponse',
  'typeYourAnswer': 'Tapez votre réponse',
  'securityQuestionHelpText': 'La question de sécurité vous permet de réinitialiser votre mot de passe. Choisissez une question facile à retenir.',
  'pleaseEnterAnswer': 'Veuillez entrer une réponse.',
  'confirm': 'Confirmer',
  'pleaseEnterRecoveryAnswer': 'Veuillez entrer une réponse à la question de récupération.',
  'somePermissionsNotGranted': "Certaines autorisations n'ont pas été accordées. Réessayez.",
  'pleaseGrantPermission': "Veuillez accorder les autorisations pour utiliser l'application.",
  'passwordOnlyNumbers': 'Le mot de passe ne peut contenir que des chiffres',
  'setPassword': 'Définir le mot de passe',
  'setPasswordDesc': 'Entrez un mot de passe de 4 à 8 chiffres dans la calculatrice et appuyez sur "=" pour confirmer.',
  'confirmPasswordTitle': 'Confirmer le mot de passe',
  'confirmPasswordDesc': 'Entrez à nouveau votre mot de passe et appuyez sur "=" pour confirmer.',
  'mismatchTitle': 'Non concordant',
  'passwordMismatchDesc': 'Les mots de passe ne correspondent pas. Veuillez réessayer.',
  'invalidPasswordTitle': 'Mot de passe invalide',
  'passwordLengthError': 'Le mot de passe doit contenir 4 à 8 chiffres.',
  'tooManyWrongAttempts': 'Trop de tentatives erronées ({max}). Selfie capturé.',
  'authenticateToUnlock': "Authentifiez-vous pour déverrouiller",
  'sharingFile': 'Partage du fichier...',
  'fileUnhiddenRestored': 'Fichier affiché et restauré sur le dispositif',
  'movedTo': 'Déplacé vers',
  'noFiles': 'Aucun fichier',
  'unhide': 'Afficher',
  'restoreFileToDevice': 'Restaurer le fichier sur le dispositif',
  'move': 'Déplacer',
  'moveToAnotherFolder': 'Déplacer vers un autre dossier',
  'openWith': 'Ouvrir avec',
  'openUsingAnotherApp': 'Ouvrir avec une autre application',
  'openingExternalApp': "Ouverture avec l'application externe...",
  'moveToRecycleBinFileQ': 'Déplacer "{name}" vers la corbeille ?',
  'failedUnlockAttempts': '{count} tentative(s) de déverrouillage échouée(s) détectée(s) en votre absence.',
  'lastAttempt': 'Dernière tentative',
};

// ── German ───────────────────────────────────────────────────────────────
const _de = <String, String>{
  'vault': 'Tresor',
  'notes': 'Notizen',
  'recycleBin': 'Papierkorb',
  'settings': 'Einstellungen',
  'about': 'Über',
  'yourSecretsGuarded': 'Ihre Geheimnisse, geschützt.',
  'general': 'Allgemein',
  'safe': 'Sicherheit',
  'disguiseIcon': 'Tarn-Symbol',
  'privateCamera': 'Private Kamera',
  'advanced': 'Erweitert',
  'manageSubscriptions': 'Abonnements verwalten',
  'changeLanguage': 'Sprache ändern',
  'share': 'Teilen',
  'clearCache': 'Cache leeren',
  'clearMemory': 'Speicher leeren',
  'cancel': 'ABBRECHEN',
  'delete': 'LÖSCHEN',
  'restore': 'Wiederherstellen',
  'save': 'SPEICHERN',
  'create': 'ERSTELLEN',
  'ok': 'OK',
  'edit': 'Bearbeiten',
  'selectAll': 'Alle auswählen',
  'pictures': 'Bilder',
  'videos': 'Videos',
  'files': 'Dateien',
  'createNewFolder': 'Neuen Ordner erstellen',
  'folderName': 'Ordnername',
  'calculator': 'Taschenrechner',
  'searchNotes': 'Notizen suchen...',
  'noNotesYet': 'Noch keine Notizen',
  'justNow': 'Gerade eben',
  'rateUs': 'Bewerten Sie uns',
  'privacyPolicy': 'Datenschutzrichtlinie',
  'termsOfService': 'Nutzungsbedingungen',
  'developedBy': 'Entwickelt von  ',
  'cacheCleared': 'Cache erfolgreich geleert',
  'memoryCleared': 'Speicher erfolgreich geleert',
  'folderCreatedMsg': 'Ordner "{name}" erstellt',
  'createSubfolder': 'Unterordner erstellen',
  'subfolderName': 'Name des Unterordners',
  'subfolderAlreadyExists': 'Unterordner existiert bereits',
  'subfolderCreatedMsg': 'Unterordner "{name}" erstellt',
  'deleteSubfolder': 'Unterordner löschen?',
  'deleteSubfolderWithFiles': '"{folder}" löschen und {count} Datei(en) in den Papierkorb verschieben?',
  'deleteEmptySubfolderQ': 'Leeren Unterordner "{folder}" löschen?',
  'subfolderDeletedMsg': 'Unterordner "{folder}" gelöscht',
  'subfolderDeletedWithFilesMsg': 'Unterordner "{folder}" gelöscht, {count} Datei(en) in den Papierkorb verschoben',
  'subfoldersCount': '{count} Unterordner',
  'calculatorVault': 'CalcSafe',
  'permissionDesc': 'Um Ihre privaten Dateien sicher zu speichern und zu schützen, benötigt diese App Zugriff auf den Gerätespeicher, die Kamera und die Foto-/Mediathek.',
  'enableInDeviceSettings': 'Speicher-, Kamera- und Foto-/Medienberechtigungen sind zur Nutzung dieser App erforderlich. Bitte aktivieren Sie diese in den Geräteeinstellungen.',
  'storagePermissionMsg': 'Diese App benötigt Speicher-, Kamera- und Foto-/Medienberechtigungen.',
  'grant': 'Gewähren',
  'welcome': 'Willkommen!',
  'setupPasswordDesc': 'Richten Sie den Passwortschutz ein.\nTippen Sie auf Weiter.',
  'next': 'Weiter',
  'recoveryQuestionTitle': 'Wiederherstellungsfrage',
  'securityQuestionChooseDesc': 'Wählen Sie eine Sicherheitsfrage zur Passwortwiederherstellung.',
  'yourAnswer': 'Ihre Antwort',
  'typeYourAnswer': 'Geben Sie Ihre Antwort ein',
  'securityQuestionHelpText': 'Die Sicherheitsfrage ermöglicht das Zurücksetzen des Passworts. Wählen Sie eine leicht merkbare Frage.',
  'pleaseEnterAnswer': 'Bitte geben Sie eine Antwort ein.',
  'confirm': 'Bestätigen',
  'pleaseEnterRecoveryAnswer': 'Bitte beantworten Sie die Wiederherstellungsfrage.',
  'somePermissionsNotGranted': 'Einige Berechtigungen wurden nicht erteilt. Bitte erneut versuchen.',
  'pleaseGrantPermission': 'Bitte erteilen Sie die Berechtigung zur Nutzung der App.',
  'passwordOnlyNumbers': 'Das Passwort darf nur Zahlen enthalten',
  'setPassword': 'Passwort festlegen',
  'setPasswordDesc': 'Geben Sie ein 4–8-stelliges Passwort ein und drücken Sie "=" zur Bestätigung.',
  'confirmPasswordTitle': 'Passwort bestätigen',
  'confirmPasswordDesc': 'Geben Sie Ihr Passwort erneut ein und drücken Sie "=".',
  'mismatchTitle': 'Nicht übereinstimmend',
  'passwordMismatchDesc': 'Passwörter stimmen nicht überein. Bitte erneut eingeben.',
  'invalidPasswordTitle': 'Ungültiges Passwort',
  'passwordLengthError': 'Das Passwort muss 4–8 Ziffern haben.',
  'tooManyWrongAttempts': 'Zu viele Fehlversuche ({max}). Selfie aufgenommen.',
  'authenticateToUnlock': 'Authentifizieren zum Entsperren',
  'sharingFile': 'Datei wird geteilt...',
  'fileUnhiddenRestored': 'Datei eingeblendet und auf Gerät wiederhergestellt',
  'movedTo': 'Verschoben nach',
  'noFiles': 'Keine Dateien',
  'unhide': 'Einblenden',
  'restoreFileToDevice': 'Datei auf Gerät wiederherstellen',
  'move': 'Verschieben',
  'moveToAnotherFolder': 'In anderen Ordner verschieben',
  'openWith': 'Öffnen mit',
  'openUsingAnotherApp': 'Mit anderer App öffnen',
  'openingExternalApp': 'Wird mit externer App geöffnet...',
  'moveToRecycleBinFileQ': '"{name}" in den Papierkorb verschieben?',
  'failedUnlockAttempts': '{count} fehlgeschlagene Entsperrversuche während Ihrer Abwesenheit erkannt.',
  'lastAttempt': 'Letzter Versuch',
};

// ── Italian ──────────────────────────────────────────────────────────────
const _it = <String, String>{
  'vault': 'Cassaforte',
  'notes': 'Note',
  'recycleBin': 'Cestino',
  'settings': 'Impostazioni',
  'about': 'Informazioni',
  'yourSecretsGuarded': 'I tuoi segreti, protetti.',
  'general': 'Generale',
  'safe': 'Sicurezza',
  'disguiseIcon': 'Icona mascherata',
  'privateCamera': 'Fotocamera Privata',
  'advanced': 'Avanzato',
  'manageSubscriptions': 'Gestisci Abbonamenti',
  'changeLanguage': 'Cambia Lingua',
  'share': 'Condividi',
  'clearCache': 'Svuota Cache',
  'clearMemory': 'Svuota Memoria',
  'cancel': 'ANNULLA',
  'delete': 'ELIMINA',
  'restore': 'Ripristina',
  'save': 'SALVA',
  'create': 'CREA',
  'ok': 'OK',
  'edit': 'Modifica',
  'selectAll': 'Seleziona Tutto',
  'pictures': 'Immagini',
  'videos': 'Video',
  'files': 'File',
  'createNewFolder': 'Crea Nuova Cartella',
  'folderName': 'Nome cartella',
  'calculator': 'Calcolatrice',
  'searchNotes': 'Cerca note...',
  'noNotesYet': 'Nessuna nota',
  'justNow': 'Proprio ora',
  'rateUs': 'Valutaci',
  'privacyPolicy': 'Informativa sulla Privacy',
  'termsOfService': 'Termini di Servizio',
  'developedBy': 'Sviluppato da  ',
  'cacheCleared': 'Cache svuotata con successo',
  'memoryCleared': 'Memoria svuotata con successo',
  'folderCreatedMsg': 'Cartella "{name}" creata',
  'createSubfolder': 'Crea Sottocartella',
  'subfolderName': 'Nome sottocartella',
  'subfolderAlreadyExists': 'La sottocartella esiste già',
  'subfolderCreatedMsg': 'Sottocartella "{name}" creata',
  'deleteSubfolder': 'Eliminare sottocartella?',
  'deleteSubfolderWithFiles': 'Eliminare "{folder}" e spostare {count} file nel Cestino?',
  'deleteEmptySubfolderQ': 'Eliminare la sottocartella vuota "{folder}"?',
  'subfolderDeletedMsg': 'Sottocartella "{folder}" eliminata',
  'subfolderDeletedWithFilesMsg': 'Sottocartella "{folder}" eliminata, {count} file spostati nel Cestino',
  'subfoldersCount': '{count} sottocartella/e',
  'calculatorVault': 'CalcSafe',
  'permissionDesc': "Per archiviare e proteggere in modo sicuro i tuoi file privati, questa app ha bisogno di accedere all'archiviazione del dispositivo, alla fotocamera e alla libreria foto/media.",
  'enableInDeviceSettings': "Le autorizzazioni per archiviazione, fotocamera e foto/media sono necessarie per usare questa app. Abilitale nelle impostazioni del dispositivo.",
  'storagePermissionMsg': "Questa app richiede le autorizzazioni per archiviazione, fotocamera e foto/media per funzionare.",
  'grant': 'Concedi',
  'welcome': 'Benvenuto!',
  'setupPasswordDesc': 'Configura la protezione con password.\nTocca Avanti per continuare.',
  'next': 'Avanti',
  'recoveryQuestionTitle': 'Domanda di recupero',
  'securityQuestionChooseDesc': 'Scegli una domanda di sicurezza per recuperare la password.',
  'yourAnswer': 'La tua risposta',
  'typeYourAnswer': 'Digita la tua risposta',
  'securityQuestionHelpText': 'La domanda di sicurezza ti permette di reimpostare la password. Scegli una domanda facile da ricordare.',
  'pleaseEnterAnswer': 'Inserisci una risposta.',
  'confirm': 'Conferma',
  'pleaseEnterRecoveryAnswer': 'Inserisci una risposta alla domanda di recupero.',
  'somePermissionsNotGranted': 'Alcune autorizzazioni non sono state concesse. Riprova.',
  'pleaseGrantPermission': "Concedi le autorizzazioni per usare l'app.",
  'passwordOnlyNumbers': 'La password può contenere solo numeri',
  'setPassword': 'Imposta password',
  'setPasswordDesc': 'Inserisci una password di 4–8 cifre nella calcolatrice e premi "=" per confermare.',
  'confirmPasswordTitle': 'Conferma password',
  'confirmPasswordDesc': 'Reinserisci la password e premi "=" per confermare.',
  'mismatchTitle': 'Non corrispondente',
  'passwordMismatchDesc': 'Le password non corrispondono. Reinserisci.',
  'invalidPasswordTitle': 'Password non valida',
  'passwordLengthError': 'La password deve essere di 4–8 cifre.',
  'tooManyWrongAttempts': 'Troppi tentativi errati ({max}). Selfie catturato.',
  'authenticateToUnlock': 'Autenticati per sbloccare',
  'sharingFile': 'Condivisione file...',
  'fileUnhiddenRestored': 'File mostrato e ripristinato sul dispositivo',
  'movedTo': 'Spostato in',
  'noFiles': 'Nessun file',
  'unhide': 'Mostra',
  'restoreFileToDevice': 'Ripristina file sul dispositivo',
  'move': 'Sposta',
  'moveToAnotherFolder': 'Sposta in altra cartella',
  'openWith': 'Apri con',
  'openUsingAnotherApp': "Apri con un'altra app",
  'openingExternalApp': "Apertura con app esterna...",
  'moveToRecycleBinFileQ': 'Spostare "{name}" nel cestino?',
  'failedUnlockAttempts': '{count} tentativo/i di sblocco fallito/i rilevato/i in tua assenza.',
  'lastAttempt': 'Ultimo tentativo',
};

// ── Thai ─────────────────────────────────────────────────────────────────
const _th = <String, String>{
  'vault': 'ตู้เซฟ',
  'notes': 'บันทึก',
  'recycleBin': 'ถังขยะ',
  'settings': 'ตั้งค่า',
  'about': 'เกี่ยวกับ',
  'yourSecretsGuarded': 'ความลับของคุณ ปลอดภัย',
  'general': 'ทั่วไป',
  'safe': 'ความปลอดภัย',
  'disguiseIcon': 'ไอคอนปลอมตัว',
  'privateCamera': 'กล้องส่วนตัว',
  'advanced': 'ขั้นสูง',
  'manageSubscriptions': 'จัดการการสมัครสมาชิก',
  'changeLanguage': 'เปลี่ยนภาษา',
  'share': 'แชร์',
  'clearCache': 'ล้างแคช',
  'clearMemory': 'ล้างหน่วยความจำ',
  'cancel': 'ยกเลิก',
  'delete': 'ลบ',
  'restore': 'กู้คืน',
  'save': 'บันทึก',
  'create': 'สร้าง',
  'ok': 'ตกลง',
  'edit': 'แก้ไข',
  'selectAll': 'เลือกทั้งหมด',
  'pictures': 'รูปภาพ',
  'videos': 'วิดีโอ',
  'files': 'ไฟล์',
  'createNewFolder': 'สร้างโฟลเดอร์ใหม่',
  'folderName': 'ชื่อโฟลเดอร์',
  'calculator': 'เครื่องคิดเลข',
  'searchNotes': 'ค้นหาบันทึก...',
  'noNotesYet': 'ยังไม่มีบันทึก',
  'justNow': 'เมื่อกี้',
  'rateUs': 'ให้คะแนนเรา',
  'privacyPolicy': 'นโยบายความเป็นส่วนตัว',
  'termsOfService': 'เงื่อนไขการใช้บริการ',
  'developedBy': 'พัฒนาโดย  ',
  'cacheCleared': 'ล้างแคชเรียบร้อย',
  'memoryCleared': 'ล้างหน่วยความจำเรียบร้อย',
  'folderCreatedMsg': 'สร้างโฟลเดอร์ "{name}" แล้ว',
  'createSubfolder': 'สร้างโฟลเดอร์ย่อย',
  'subfolderName': 'ชื่อโฟลเดอร์ย่อย',
  'subfolderAlreadyExists': 'โฟลเดอร์ย่อยมีอยู่แล้ว',
  'subfolderCreatedMsg': 'สร้างโฟลเดอร์ย่อย "{name}" แล้ว',
  'deleteSubfolder': 'ลบโฟลเดอร์ย่อย?',
  'deleteSubfolderWithFiles': 'ลบ "{folder}" และย้าย {count} ไฟล์ไปถังขยะ?',
  'deleteEmptySubfolderQ': 'ลบโฟลเดอร์ย่อยว่าง "{folder}"?',
  'subfolderDeletedMsg': 'ลบโฟลเดอร์ย่อย "{folder}" แล้ว',
  'subfolderDeletedWithFilesMsg': 'ลบโฟลเดอร์ย่อย "{folder}" แล้ว, ย้าย {count} ไฟล์ไปถังขยะ',
  'subfoldersCount': '{count} โฟลเดอร์ย่อย',
  'calculatorVault': 'CalcSafe',
  'permissionDesc': 'เพื่อจัดเก็บและปกป้องไฟล์ส่วนตัวของคุณอย่างปลอดภัย แอปนี้ต้องการเข้าถึงพื้นที่จัดเก็บ กล้อง และคลังรูปภาพ/สื่อของอุปกรณ์',
  'enableInDeviceSettings': 'ต้องการสิทธิ์พื้นที่จัดเก็บ กล้อง และรูปภาพ/สื่อเพื่อใช้แอปนี้ กรุณาเปิดใช้งานในการตั้งค่าอุปกรณ์',
  'storagePermissionMsg': 'แอปนี้ต้องการสิทธิ์การจัดเก็บ กล้อง และรูปภาพ/สื่อเพื่อทำงาน',
  'grant': 'อนุญาต',
  'welcome': 'ยินดีต้อนรับ!',
  'setupPasswordDesc': 'กรุณาตั้งค่าการป้องกันด้วยรหัสผ่าน\nแตะถัดไปเพื่อดำเนินการต่อ',
  'next': 'ถัดไป',
  'recoveryQuestionTitle': 'คำถามกู้คืน',
  'securityQuestionChooseDesc': 'เลือกคำถามความปลอดภัยเพื่อกู้คืนรหัสผ่าน',
  'yourAnswer': 'คำตอบของคุณ',
  'typeYourAnswer': 'พิมพ์คำตอบ',
  'securityQuestionHelpText': 'คำถามความปลอดภัยช่วยให้คุณรีเซ็ตรหัสผ่านได้ เลือกคำถามที่จำง่าย',
  'pleaseEnterAnswer': 'กรุณากรอกคำตอบ',
  'confirm': 'ยืนยัน',
  'pleaseEnterRecoveryAnswer': 'กรุณากรอกคำตอบสำหรับคำถามกู้คืน',
  'somePermissionsNotGranted': 'สิทธิ์บางอย่างไม่ได้รับอนุญาต กรุณาลองอีกครั้ง',
  'pleaseGrantPermission': 'กรุณาให้สิทธิ์เพื่อใช้แอป',
  'passwordOnlyNumbers': 'รหัสผ่านใส่ได้เฉพาะตัวเลข',
  'setPassword': 'ตั้งรหัสผ่าน',
  'setPasswordDesc': 'ใส่รหัสผ่าน 4-8 หลักในเครื่องคิดเลขแล้วกด "=" เพื่อยืนยัน',
  'confirmPasswordTitle': 'ยืนยันรหัสผ่าน',
  'confirmPasswordDesc': 'ใส่รหัสผ่านอีกครั้งแล้วกด "=" เพื่อยืนยัน',
  'mismatchTitle': 'ไม่ตรงกัน',
  'passwordMismatchDesc': 'รหัสผ่านไม่ตรงกัน กรุณาใส่ใหม่',
  'invalidPasswordTitle': 'รหัสผ่านไม่ถูกต้อง',
  'passwordLengthError': 'รหัสผ่านต้องมี 4-8 หลัก',
  'tooManyWrongAttempts': 'ลองผิดมากเกินไป ({max} ครั้ง) ถ่ายเซลฟี่แล้ว',
  'authenticateToUnlock': 'ยืนยันตัวตนเพื่อปลดล็อก',
  'sharingFile': 'กำลังแชร์ไฟล์...',
  'fileUnhiddenRestored': 'ยกเลิกซ่อนไฟล์และกู้คืนไปยังอุปกรณ์แล้ว',
  'movedTo': 'ย้ายไปที่',
  'noFiles': 'ไม่มีไฟล์',
  'unhide': 'ยกเลิกซ่อน',
  'restoreFileToDevice': 'กู้คืนไฟล์ไปยังอุปกรณ์',
  'move': 'ย้าย',
  'moveToAnotherFolder': 'ย้ายไปโฟลเดอร์อื่น',
  'openWith': 'เปิดด้วย',
  'openUsingAnotherApp': 'เปิดด้วยแอปอื่น',
  'openingExternalApp': 'กำลังเปิดด้วยแอปภายนอก...',
  'moveToRecycleBinFileQ': 'ย้าย "{name}" ไปถังขยะ?',
  'failedUnlockAttempts': 'ตรวจพบการปลดล็อกล้มเหลว {count} ครั้งขณะคุณไม่อยู่',
  'lastAttempt': 'ครั้งล่าสุด',
};

// ── Hindi ────────────────────────────────────────────────────────────────
const _hi = <String, String>{
  'vault': 'तिजोरी',
  'notes': 'नोट्स',
  'recycleBin': 'रीसायकल बिन',
  'settings': 'सेटिंग्स',
  'about': 'के बारे में',
  'yourSecretsGuarded': 'आपके रहस्य, सुरक्षित।',
  'general': 'सामान्य',
  'safe': 'सुरक्षा',
  'disguiseIcon': 'छद्म आइकन',
  'privateCamera': 'निजी कैमरा',
  'advanced': 'उन्नत',
  'manageSubscriptions': 'सदस्यता प्रबंधित करें',
  'changeLanguage': 'भाषा बदलें',
  'share': 'साझा करें',
  'clearCache': 'कैश साफ़ करें',
  'clearMemory': 'मेमोरी साफ़ करें',
  'cancel': 'रद्द करें',
  'delete': 'हटाएं',
  'restore': 'पुनर्स्थापित',
  'save': 'सहेजें',
  'create': 'बनाएं',
  'ok': 'ठीक है',
  'edit': 'संपादित करें',
  'selectAll': 'सभी चुनें',
  'pictures': 'चित्र',
  'videos': 'वीडियो',
  'files': 'फ़ाइलें',
  'createNewFolder': 'नया फ़ोल्डर बनाएं',
  'folderName': 'फ़ोल्डर का नाम',
  'calculator': 'कैलकुलेटर',
  'searchNotes': 'नोट्स खोजें...',
  'noNotesYet': 'अभी कोई नोट नहीं',
  'justNow': 'अभी',
  'rateUs': 'हमें रेट करें',
  'privacyPolicy': 'गोपनीयता नीति',
  'termsOfService': 'सेवा की शर्तें',
  'developedBy': 'द्वारा विकसित  ',
  'cacheCleared': 'कैश सफलतापूर्वक साफ़ हो गया',
  'memoryCleared': 'मेमोरी सफलतापूर्वक साफ़ हो गई',
  'folderCreatedMsg': 'फ़ोल्डर "{name}" बनाया गया',
  'createSubfolder': 'सबफ़ोल्डर बनाएं',
  'subfolderName': 'सबफ़ोल्डर का नाम',
  'subfolderAlreadyExists': 'सबफ़ोल्डर पहले से मौजूद है',
  'subfolderCreatedMsg': 'सबफ़ोल्डर "{name}" बनाया गया',
  'deleteSubfolder': 'सबफ़ोल्डर हटाएं?',
  'deleteSubfolderWithFiles': '"{folder}" हटाएं और {count} फ़ाइल(ें) रीसायकल बिन में भेजें?',
  'deleteEmptySubfolderQ': 'खाली सबफ़ोल्डर "{folder}" हटाएं?',
  'subfolderDeletedMsg': 'सबफ़ोल्डर "{folder}" हटाया गया',
  'subfolderDeletedWithFilesMsg': 'सबफ़ोल्डर "{folder}" हटाया गया, {count} फ़ाइल(ें) रीसायकल बिन में भेजी गईं',
  'subfoldersCount': '{count} सबफ़ोल्डर',
  'calculatorVault': 'CalcSafe',
  'permissionDesc': 'आपकी निजी फ़ाइलों को सुरक्षित रूप से संग्रहीत और सुरक्षित करने के लिए, इस ऐप को डिवाइस स्टोरेज, कैमरा और फ़ोटो/मीडिया लाइब्रेरी तक पहुंच की आवश्यकता है।',
  'enableInDeviceSettings': 'इस ऐप का उपयोग करने के लिए स्टोरेज, कैमरा और फ़ोटो/मीडिया अनुमतियां आवश्यक हैं। कृपया उन्हें डिवाइस सेटिंग्स में सक्षम करें।',
  'storagePermissionMsg': 'इस ऐप को काम करने के लिए स्टोरेज, कैमरा और फ़ोटो/मीडिया अनुमतियां चाहिए।',
  'grant': 'अनुमति दें',
  'welcome': 'स्वागत है!',
  'setupPasswordDesc': 'कृपया पासवर्ड सुरक्षा सेट करें।\nजारी रखने के लिए अगला टैप करें।',
  'next': 'अगला',
  'recoveryQuestionTitle': 'रिकवरी प्रश्न',
  'securityQuestionChooseDesc': 'पासवर्ड रिकवरी के लिए एक सुरक्षा प्रश्न चुनें।',
  'yourAnswer': 'आपका उत्तर',
  'typeYourAnswer': 'अपना उत्तर लिखें',
  'securityQuestionHelpText': 'सुरक्षा प्रश्न पासवर्ड भूलने पर रीसेट करने में मदद करता है। याद रखने में आसान प्रश्न चुनें।',
  'pleaseEnterAnswer': 'कृपया उत्तर दर्ज करें।',
  'confirm': 'पुष्टि करें',
  'pleaseEnterRecoveryAnswer': 'कृपया रिकवरी प्रश्न का उत्तर दर्ज करें।',
  'somePermissionsNotGranted': 'कुछ अनुमतियां नहीं दी गईं। कृपया पुनः प्रयास करें।',
  'pleaseGrantPermission': 'ऐप उपयोग करने के लिए कृपया अनुमति दें।',
  'passwordOnlyNumbers': 'पासवर्ड में केवल अंक हो सकते हैं',
  'setPassword': 'पासवर्ड सेट करें',
  'setPasswordDesc': 'कैलकुलेटर में 4-8 अंकों का पासवर्ड दर्ज करें और "=" दबाकर पुष्टि करें।',
  'confirmPasswordTitle': 'पासवर्ड की पुष्टि करें',
  'confirmPasswordDesc': 'पासवर्ड फिर से दर्ज करें और "=" दबाकर पुष्टि करें।',
  'mismatchTitle': 'मेल नहीं खाता',
  'passwordMismatchDesc': 'पासवर्ड मेल नहीं खाते। कृपया फिर से दर्ज करें।',
  'invalidPasswordTitle': 'अमान्य पासवर्ड',
  'passwordLengthError': 'पासवर्ड 4-8 अंकों का होना चाहिए।',
  'tooManyWrongAttempts': 'बहुत अधिक गलत प्रयास ({max})। सेल्फी ली गई।',
  'authenticateToUnlock': 'अनलॉक करने के लिए प्रमाणित करें',
  'sharingFile': 'फ़ाइल साझा की जा रही है...',
  'fileUnhiddenRestored': 'फ़ाइल दिखाई गई और डिवाइस पर पुनर्स्थापित',
  'movedTo': 'में ले जाया गया',
  'noFiles': 'कोई फ़ाइल नहीं',
  'unhide': 'दिखाएं',
  'restoreFileToDevice': 'फ़ाइल डिवाइस पर पुनर्स्थापित करें',
  'move': 'स्थानांतरित करें',
  'moveToAnotherFolder': 'दूसरे फ़ोल्डर में ले जाएं',
  'openWith': 'इसके साथ खोलें',
  'openUsingAnotherApp': 'दूसरे ऐप से खोलें',
  'openingExternalApp': 'बाहरी ऐप से खोला जा रहा है...',
  'moveToRecycleBinFileQ': '"{name}" को रीसायकल बिन में ले जाएं?',
  'failedUnlockAttempts': 'आपकी अनुपस्थिति में {count} असफल अनलॉक प्रयास पाए गए।',
  'lastAttempt': 'अंतिम प्रयास',
};
