import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('tr'),
  ];

  /// Application name shown in the app bar and the launcher.
  ///
  /// In tr, this message translates to:
  /// **'Yalın Üretim Asistanı'**
  String get appTitle;

  /// Button label to retry a failed operation.
  ///
  /// In tr, this message translates to:
  /// **'Tekrar dene'**
  String get commonRetry;

  /// Shown while data is being loaded.
  ///
  /// In tr, this message translates to:
  /// **'Yükleniyor…'**
  String get commonLoading;

  /// Title of the generic error view.
  ///
  /// In tr, this message translates to:
  /// **'Bir şeyler ters gitti'**
  String get errorGenericTitle;

  /// Body of the generic error view.
  ///
  /// In tr, this message translates to:
  /// **'İşlem tamamlanamadı. Lütfen biraz sonra tekrar deneyin.'**
  String get errorGenericMessage;

  /// Shown when a list has no items.
  ///
  /// In tr, this message translates to:
  /// **'Burada henüz bir şey yok.'**
  String get emptyGenericMessage;

  /// Temporary message on the home page until features are added.
  ///
  /// In tr, this message translates to:
  /// **'Ekranlar yakında burada olacak.'**
  String get homeEmptyMessage;

  /// App bar title of the sign-in screen.
  ///
  /// In tr, this message translates to:
  /// **'Giriş'**
  String get loginTitle;

  /// Title shown when the user opens an unknown route.
  ///
  /// In tr, this message translates to:
  /// **'Sayfa bulunamadı'**
  String get notFoundTitle;

  /// Message shown when the user opens an unknown route.
  ///
  /// In tr, this message translates to:
  /// **'Aradığınız sayfa mevcut değil.'**
  String get notFoundMessage;

  /// Button label that navigates to the home page.
  ///
  /// In tr, this message translates to:
  /// **'Ana sayfaya dön'**
  String get commonGoHome;

  /// Shown when the device cannot reach the server.
  ///
  /// In tr, this message translates to:
  /// **'Sunucuya ulaşılamıyor. İnternet bağlantınızı kontrol edin.'**
  String get errorNetwork;

  /// Shown on HTTP 401.
  ///
  /// In tr, this message translates to:
  /// **'Oturumunuzun süresi doldu. Lütfen tekrar giriş yapın.'**
  String get errorUnauthorized;

  /// Shown on HTTP 403.
  ///
  /// In tr, this message translates to:
  /// **'Bu işlem için yetkiniz yok.'**
  String get errorForbidden;

  /// Shown on HTTP 404.
  ///
  /// In tr, this message translates to:
  /// **'Aradığınız kayıt bulunamadı.'**
  String get errorNotFound;

  /// Shown on HTTP 409 (optimistic concurrency conflict).
  ///
  /// In tr, this message translates to:
  /// **'Bu kayıt başka biri tarafından değiştirildi. Lütfen güncel hâlini kontrol edin.'**
  String get errorConflict;

  /// Shown on HTTP 400 validation errors.
  ///
  /// In tr, this message translates to:
  /// **'Lütfen işaretli alanları kontrol edin.'**
  String get errorValidation;

  /// Title of the card on the home page that shows whether the backend is reachable.
  ///
  /// In tr, this message translates to:
  /// **'Sunucu bağlantısı'**
  String get serverStatusTitle;

  /// Shown while the app is asking the backend for its health.
  ///
  /// In tr, this message translates to:
  /// **'Kontrol ediliyor…'**
  String get serverStatusChecking;

  /// Shown when the backend answered Healthy.
  ///
  /// In tr, this message translates to:
  /// **'Bağlı'**
  String get serverStatusOnline;

  /// Shown when the backend answered Degraded.
  ///
  /// In tr, this message translates to:
  /// **'Bağlı, bazı servisler yavaş çalışıyor'**
  String get serverStatusDegraded;

  /// Tooltip of the button that checks the backend again.
  ///
  /// In tr, this message translates to:
  /// **'Yeniden kontrol et'**
  String get serverStatusRefresh;

  /// Shown on the start-up screen while the stored session is checked.
  ///
  /// In tr, this message translates to:
  /// **'Oturum kontrol ediliyor…'**
  String get splashChecking;

  /// Greeting on the home page.
  ///
  /// In tr, this message translates to:
  /// **'Hoş geldin, {name}'**
  String homeWelcome(String name);

  /// Tooltip of the sign-out button on the home page.
  ///
  /// In tr, this message translates to:
  /// **'Çıkış yap'**
  String get homeSignOut;

  /// Short line under the app name on the sign-in screen.
  ///
  /// In tr, this message translates to:
  /// **'Devam etmek için hesabınızla giriş yapın.'**
  String get loginSubtitle;

  /// Label of the user name field on the sign-in screen.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı adı'**
  String get loginUserName;

  /// Label of the password field on the sign-in screen.
  ///
  /// In tr, this message translates to:
  /// **'Şifre'**
  String get loginPassword;

  /// Button that signs the user in.
  ///
  /// In tr, this message translates to:
  /// **'Giriş yap'**
  String get loginSubmit;

  /// Shown when the server rejects the user name or password. Does not say which one was wrong.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı adı veya şifre hatalı.'**
  String get loginInvalidCredentials;

  /// Shown under a form field that was left empty.
  ///
  /// In tr, this message translates to:
  /// **'Bu alan zorunludur.'**
  String get fieldRequired;

  /// Shown on HTTP 429 (too many attempts).
  ///
  /// In tr, this message translates to:
  /// **'Çok fazla deneme yapıldı. Lütfen bir dakika sonra tekrar deneyin.'**
  String get errorRateLimited;

  /// App bar title of the change-password screen.
  ///
  /// In tr, this message translates to:
  /// **'Şifrenizi değiştirin'**
  String get changePasswordTitle;

  /// Explains why a user with a temporary password must change it.
  ///
  /// In tr, this message translates to:
  /// **'Hesabınızın şifresini bir yönetici belirledi. Devam etmek için kendi şifrenizi belirleyin.'**
  String get changePasswordRequiredInfo;

  /// Label of the current password field.
  ///
  /// In tr, this message translates to:
  /// **'Mevcut şifre'**
  String get changePasswordCurrent;

  /// Label of the new password field.
  ///
  /// In tr, this message translates to:
  /// **'Yeni şifre'**
  String get changePasswordNew;

  /// Label of the field that repeats the new password.
  ///
  /// In tr, this message translates to:
  /// **'Yeni şifre (tekrar)'**
  String get changePasswordConfirm;

  /// Button that changes the password.
  ///
  /// In tr, this message translates to:
  /// **'Şifreyi değiştir'**
  String get changePasswordSubmit;

  /// Shown when the new password is too short.
  ///
  /// In tr, this message translates to:
  /// **'Şifre en az {min} karakter olmalı.'**
  String changePasswordTooShort(int min);

  /// Shown when the new password equals the current one.
  ///
  /// In tr, this message translates to:
  /// **'Yeni şifre mevcut şifreden farklı olmalı.'**
  String get changePasswordSameAsCurrent;

  /// Shown when the repeated new password differs.
  ///
  /// In tr, this message translates to:
  /// **'Şifreler eşleşmiyor.'**
  String get changePasswordMismatch;

  /// Shown when the server rejects the current password.
  ///
  /// In tr, this message translates to:
  /// **'Mevcut şifre hatalı.'**
  String get changePasswordWrongCurrent;

  /// Title shown when the user's role may not open a page.
  ///
  /// In tr, this message translates to:
  /// **'Bu sayfaya erişiminiz yok'**
  String get forbiddenTitle;

  /// Message shown when the user's role may not open a page.
  ///
  /// In tr, this message translates to:
  /// **'Bu sayfa rolünüz için açık değil. Gerekli olduğunu düşünüyorsanız yöneticinize başvurun.'**
  String get forbiddenMessage;

  /// Shows the signed-in user's role on the home page.
  ///
  /// In tr, this message translates to:
  /// **'Rolünüz: {role}'**
  String homeRole(String role);

  /// Home page button that opens user management (admins only).
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcıları yönet'**
  String get homeManageUsers;

  /// Role name. Same names as docs/business-rules.md.
  ///
  /// In tr, this message translates to:
  /// **'Operatör'**
  String get roleOperator;

  /// Role name.
  ///
  /// In tr, this message translates to:
  /// **'Şef'**
  String get roleSupervisor;

  /// Role name.
  ///
  /// In tr, this message translates to:
  /// **'Bakım Teknisyeni'**
  String get roleTechnician;

  /// Role name.
  ///
  /// In tr, this message translates to:
  /// **'Yönetici'**
  String get roleManager;

  /// Role name.
  ///
  /// In tr, this message translates to:
  /// **'Admin'**
  String get roleAdmin;

  /// App bar title of the user management page.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcılar'**
  String get usersTitle;

  /// Hint of the search field on the user list.
  ///
  /// In tr, this message translates to:
  /// **'Ad veya kullanıcı adıyla ara'**
  String get usersSearchHint;

  /// Filter chip: active and deactivated users.
  ///
  /// In tr, this message translates to:
  /// **'Tümü'**
  String get usersAll;

  /// Filter chip for active users.
  ///
  /// In tr, this message translates to:
  /// **'Aktif'**
  String get usersActive;

  /// Filter chip for deactivated users, and the label next to such a user.
  ///
  /// In tr, this message translates to:
  /// **'Pasif'**
  String get usersInactive;

  /// Filter chip: users of every role.
  ///
  /// In tr, this message translates to:
  /// **'Tüm roller'**
  String get usersAllRoles;

  /// Shown when no user matches the search and filters.
  ///
  /// In tr, this message translates to:
  /// **'Bu filtrelere uyan kullanıcı yok.'**
  String get usersEmpty;

  /// Tooltip of the key icon next to a user with a temporary password.
  ///
  /// In tr, this message translates to:
  /// **'Geçici şifre: ilk girişte değiştirilecek'**
  String get usersTemporaryPassword;

  /// Button and page title for creating a user.
  ///
  /// In tr, this message translates to:
  /// **'Yeni kullanıcı'**
  String get usersNew;

  /// Snackbar after a user was created.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı oluşturuldu.'**
  String get usersCreated;

  /// Label of the full name field.
  ///
  /// In tr, this message translates to:
  /// **'Ad soyad'**
  String get userFormFullName;

  /// Label of the password the admin gives a new user.
  ///
  /// In tr, this message translates to:
  /// **'Geçici şifre'**
  String get userFormTemporaryPassword;

  /// Explains the temporary password under its field.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı ilk girişte bu şifreyi kendi şifresiyle değiştirecek. Şifreyi kendisine güvenli bir yoldan iletin.'**
  String get userFormPasswordInfo;

  /// Label of the role dropdown.
  ///
  /// In tr, this message translates to:
  /// **'Rol'**
  String get userFormRole;

  /// Label of the plant dropdown.
  ///
  /// In tr, this message translates to:
  /// **'Fabrika'**
  String get userFormPlant;

  /// Plant option for an admin who manages every plant.
  ///
  /// In tr, this message translates to:
  /// **'Tüm fabrikalar (sistem yöneticisi)'**
  String get userFormAllPlants;

  /// Label of the production line dropdown.
  ///
  /// In tr, this message translates to:
  /// **'Hat'**
  String get userFormLine;

  /// Shown when the lines of the chosen plant could not be loaded.
  ///
  /// In tr, this message translates to:
  /// **'Hatlar yüklenemedi.'**
  String get userFormLinesFailed;

  /// Shown when the user name has characters the server does not accept.
  ///
  /// In tr, this message translates to:
  /// **'Yalnızca harf, rakam, nokta, alt çizgi ve tire kullanılabilir.'**
  String get userFormUserNameInvalid;

  /// Shown under the user name field on HTTP 409.
  ///
  /// In tr, this message translates to:
  /// **'Bu kullanıcı adı zaten kullanılıyor.'**
  String get userFormUserNameTaken;

  /// Shown on HTTP 403 when a plant admin picks another plant.
  ///
  /// In tr, this message translates to:
  /// **'Yalnızca kendi fabrikanızın kullanıcılarını yönetebilirsiniz.'**
  String get userFormOutsideScope;

  /// Button that creates the user.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcıyı oluştur'**
  String get userFormSubmit;

  /// Button that closes a dialog without doing anything.
  ///
  /// In tr, this message translates to:
  /// **'Vazgeç'**
  String get commonCancel;

  /// App bar title of the user detail page.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı'**
  String get userDetailTitle;

  /// Label shown when the user still has a temporary password.
  ///
  /// In tr, this message translates to:
  /// **'Geçici şifre'**
  String get userDetailTemporaryPassword;

  /// Shown instead of the actions when an admin opens their own account.
  ///
  /// In tr, this message translates to:
  /// **'Bu sizin hesabınız. Kendi hesabınızı buradan pasif yapamaz, şifrenizi buradan sıfırlayamazsınız.'**
  String get userDetailSelfInfo;

  /// Title of the card with the activate/deactivate action.
  ///
  /// In tr, this message translates to:
  /// **'Hesap durumu'**
  String get userDetailAccountSection;

  /// Explains what deactivating does.
  ///
  /// In tr, this message translates to:
  /// **'Hesap aktif. Pasif yapılırsa kullanıcı giriş yapamaz ve açık oturumları kapanır.'**
  String get userDetailActiveInfo;

  /// Shown for a deactivated user.
  ///
  /// In tr, this message translates to:
  /// **'Hesap pasif. Kullanıcı giriş yapamıyor.'**
  String get userDetailInactiveInfo;

  /// Button that deactivates the user.
  ///
  /// In tr, this message translates to:
  /// **'Pasif yap'**
  String get userDetailDeactivate;

  /// Button that activates the user again.
  ///
  /// In tr, this message translates to:
  /// **'Aktif yap'**
  String get userDetailActivate;

  /// Title of the dialog that confirms deactivation.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı pasif yapılsın mı?'**
  String get userDetailDeactivateTitle;

  /// Body of the dialog that confirms deactivation.
  ///
  /// In tr, this message translates to:
  /// **'{name} artık giriş yapamayacak ve tüm cihazlardaki oturumları kapanacak.'**
  String userDetailDeactivateMessage(String name);

  /// Title of the card with the reset-password action.
  ///
  /// In tr, this message translates to:
  /// **'Şifre'**
  String get userDetailPasswordSection;

  /// Explains what giving a temporary password does.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı şifresini unuttuysa yeni bir geçici şifre verin. Tüm cihazlardaki oturumları kapanır ve ilk girişte şifresini değiştirmesi istenir.'**
  String get userDetailPasswordInfo;

  /// Button that opens the reset-password dialog.
  ///
  /// In tr, this message translates to:
  /// **'Geçici şifre ver'**
  String get userDetailResetPassword;

  /// Title of the reset-password dialog.
  ///
  /// In tr, this message translates to:
  /// **'Yeni geçici şifre'**
  String get userDetailResetPasswordTitle;

  /// Button that sets the new temporary password.
  ///
  /// In tr, this message translates to:
  /// **'Şifreyi ver'**
  String get userDetailResetPasswordSubmit;

  /// Snackbar after activating a user.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı aktif yapıldı.'**
  String get userDetailActivated;

  /// Snackbar after deactivating a user.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı pasif yapıldı.'**
  String get userDetailDeactivated;

  /// Snackbar after giving a temporary password.
  ///
  /// In tr, this message translates to:
  /// **'Geçici şifre verildi. Kullanıcıya güvenli bir yoldan iletin.'**
  String get userDetailPasswordReset;

  /// Shown when the plant list could not be loaded.
  ///
  /// In tr, this message translates to:
  /// **'Fabrikalar yüklenemedi.'**
  String get userFormPlantsFailed;

  /// Title of the card with the edit-access action.
  ///
  /// In tr, this message translates to:
  /// **'Erişim'**
  String get userDetailAccessSection;

  /// Shows the role and explains what changing access does.
  ///
  /// In tr, this message translates to:
  /// **'Rol: {role}. Rol, fabrika veya hat değişince kullanıcının tüm oturumları kapanır.'**
  String userDetailAccessInfo(String role);

  /// Button and page title for changing role, plant and line.
  ///
  /// In tr, this message translates to:
  /// **'Erişimi değiştir'**
  String get userDetailEditAccess;

  /// Snackbar after the access was changed.
  ///
  /// In tr, this message translates to:
  /// **'Erişim güncellendi.'**
  String get userDetailAccessChanged;

  /// Explains the effect of saving on the edit-access page.
  ///
  /// In tr, this message translates to:
  /// **'Kaydettiğinizde kullanıcının tüm cihazlardaki oturumları kapanır; yeni yetkileriyle tekrar giriş yapması gerekir.'**
  String get editAccessInfo;

  /// Button that saves the new access.
  ///
  /// In tr, this message translates to:
  /// **'Kaydet'**
  String get editAccessSave;

  /// App bar title of the profile page and tooltip of its button.
  ///
  /// In tr, this message translates to:
  /// **'Profil'**
  String get profileTitle;

  /// Title of the password card on the profile page.
  ///
  /// In tr, this message translates to:
  /// **'Şifre'**
  String get profilePasswordSection;

  /// Explains what changing the password does.
  ///
  /// In tr, this message translates to:
  /// **'Şifrenizi değiştirdiğinizde diğer cihazlardaki oturumlarınız kapanır; bu cihazda oturumunuz açık kalır.'**
  String get profilePasswordInfo;

  /// Button on the profile page, and title of the page it opens.
  ///
  /// In tr, this message translates to:
  /// **'Şifremi değiştir'**
  String get profileChangePassword;

  /// Snackbar after the user changed their own password.
  ///
  /// In tr, this message translates to:
  /// **'Şifreniz değiştirildi.'**
  String get profilePasswordChanged;

  /// Home page button that opens organization management (admins only).
  ///
  /// In tr, this message translates to:
  /// **'Organizasyonu yönet'**
  String get homeManageOrganization;

  /// App bar title of the organization page.
  ///
  /// In tr, this message translates to:
  /// **'Organizasyon'**
  String get organizationTitle;

  /// Button and dialog title for adding a department.
  ///
  /// In tr, this message translates to:
  /// **'Bölüm ekle'**
  String get organizationAddDepartment;

  /// Menu item and dialog title for adding a line to a department.
  ///
  /// In tr, this message translates to:
  /// **'Hat ekle'**
  String get organizationAddLine;

  /// Menu item and dialog title for adding a machine to a line.
  ///
  /// In tr, this message translates to:
  /// **'Makine ekle'**
  String get organizationAddMachine;

  /// Menu item and dialog title for renaming a department, line or machine.
  ///
  /// In tr, this message translates to:
  /// **'Yeniden adlandır'**
  String get organizationRename;

  /// Label of the name field in the add/rename dialog.
  ///
  /// In tr, this message translates to:
  /// **'Ad'**
  String get organizationName;

  /// Label of the machine code field, e.g. PR-04.
  ///
  /// In tr, this message translates to:
  /// **'Makine kodu'**
  String get organizationMachineCode;

  /// Shown when a machine code has characters the server does not accept.
  ///
  /// In tr, this message translates to:
  /// **'Yalnızca harf, rakam ve tire kullanılabilir.'**
  String get organizationCodeInvalid;

  /// How many lines a department has.
  ///
  /// In tr, this message translates to:
  /// **'{count} hat'**
  String organizationLineCount(int count);

  /// How many machines a line has.
  ///
  /// In tr, this message translates to:
  /// **'{count} makine'**
  String organizationMachineCount(int count);

  /// Shown when the admin can see no plant.
  ///
  /// In tr, this message translates to:
  /// **'Henüz fabrika yok.'**
  String get organizationNoPlants;

  /// Shown when the plant has no departments.
  ///
  /// In tr, this message translates to:
  /// **'Bu fabrikada henüz bölüm yok.'**
  String get organizationNoDepartments;

  /// Shown inside a department without lines.
  ///
  /// In tr, this message translates to:
  /// **'Henüz hat yok.'**
  String get organizationNoLines;

  /// Shown inside a line without machines.
  ///
  /// In tr, this message translates to:
  /// **'Henüz makine yok.'**
  String get organizationNoMachines;

  /// Snackbar after a change to the organization.
  ///
  /// In tr, this message translates to:
  /// **'Kaydedildi.'**
  String get organizationSaved;

  /// Shown on HTTP 409 when a name or machine code is taken.
  ///
  /// In tr, this message translates to:
  /// **'Bu ad veya kod burada zaten kullanılıyor.'**
  String get organizationConflict;

  /// App bar title of the machine page.
  ///
  /// In tr, this message translates to:
  /// **'Makine'**
  String get machineTitle;

  /// Explains what the QR label is for.
  ///
  /// In tr, this message translates to:
  /// **'Bu QR kodu makinenin üzerine yapıştırılır. Operatör duruş bildirirken kodu okutarak makineyi seçer.'**
  String get machineLabelInfo;

  /// Button that shares the QR label as an image.
  ///
  /// In tr, this message translates to:
  /// **'Etiketi paylaş'**
  String get machineShareLabel;

  /// Shown when the label image could not be created or shared.
  ///
  /// In tr, this message translates to:
  /// **'Etiket paylaşılamadı.'**
  String get machineShareFailed;

  /// Button that replaces the machine's QR code.
  ///
  /// In tr, this message translates to:
  /// **'Yeni QR üret'**
  String get machineRegenerate;

  /// Title of the dialog that confirms a new QR code.
  ///
  /// In tr, this message translates to:
  /// **'Yeni QR kodu üretilsin mi?'**
  String get machineRegenerateTitle;

  /// Body of the dialog that confirms a new QR code.
  ///
  /// In tr, this message translates to:
  /// **'Eski etiket hemen çalışmaz hâle gelir. Yeni etiketi yazdırıp makinedeki etiketin yerine yapıştırmanız gerekir.'**
  String get machineRegenerateMessage;

  /// Snackbar after a new QR code was made.
  ///
  /// In tr, this message translates to:
  /// **'Yeni QR kodu üretildi. Etiketi yenilemeyi unutmayın.'**
  String get machineRegenerated;

  /// Banner when the phone has no network and nothing is waiting to be sent.
  ///
  /// In tr, this message translates to:
  /// **'Çevrimdışı. Yaptıklarınız bu cihazda saklanıyor ve bağlantı gelince gönderilecek.'**
  String get syncOffline;

  /// Banner when the phone has no network and writes are waiting in the outbox.
  ///
  /// In tr, this message translates to:
  /// **'Çevrimdışı. {count} işlem gönderilmeyi bekliyor; bağlantı gelince otomatik gönderilecek.'**
  String syncOfflineWaiting(int count);

  /// Banner while waiting writes are being sent.
  ///
  /// In tr, this message translates to:
  /// **'{count} işlem gönderiliyor…'**
  String syncSending(int count);

  /// Title of the dialog shown when signing out with writes still waiting.
  ///
  /// In tr, this message translates to:
  /// **'Gönderilmemiş işlemler var'**
  String get profileSignOutPendingTitle;

  /// Body of the dialog shown when signing out with writes still waiting.
  ///
  /// In tr, this message translates to:
  /// **'{count} işleminiz henüz sunucuya ulaşmadı. Çıkış yaparsanız bu hesapla tekrar giriş yapana kadar gönderilmeyecek.'**
  String profileSignOutPendingMessage(int count);

  /// Button that signs out although writes are still waiting.
  ///
  /// In tr, this message translates to:
  /// **'Yine de çık'**
  String get profileSignOutPendingConfirm;

  /// Title of the page where the machine of a downtime is chosen.
  ///
  /// In tr, this message translates to:
  /// **'Makine seç'**
  String get machinePickerTitle;

  /// Big button that opens the camera to read a machine label.
  ///
  /// In tr, this message translates to:
  /// **'QR etiketini okut'**
  String get machinePickerScan;

  /// Search box above the machines of the user's line.
  ///
  /// In tr, this message translates to:
  /// **'Makine adı veya kodu'**
  String get machinePickerSearch;

  /// Shown instead of the machine list to a user without a line.
  ///
  /// In tr, this message translates to:
  /// **'Size bir hat atanmamış. Makinenin QR etiketini okutun.'**
  String get machinePickerNoLine;

  /// Shown when no machine matches the search.
  ///
  /// In tr, this message translates to:
  /// **'Aramayla eşleşen makine yok.'**
  String get machinePickerNoMatch;

  /// Snackbar when the scanned QR code is not one of our machine labels.
  ///
  /// In tr, this message translates to:
  /// **'Bu bir makine etiketi değil.'**
  String get machinePickerNotLabel;

  /// Snackbar when no machine has the scanned label, e.g. after a new label was made.
  ///
  /// In tr, this message translates to:
  /// **'Bu etiketin makinesi bulunamadı.'**
  String get machinePickerUnknownMachine;

  /// Title of the camera page.
  ///
  /// In tr, this message translates to:
  /// **'QR okut'**
  String get qrScannerTitle;

  /// Hint shown over the camera picture.
  ///
  /// In tr, this message translates to:
  /// **'Kamerayı makinenin QR etiketine tutun.'**
  String get qrScannerHint;

  /// Home page button that opens the downtime report page.
  ///
  /// In tr, this message translates to:
  /// **'Duruş bildir'**
  String get homeReportDowntime;

  /// Title of the downtime report page.
  ///
  /// In tr, this message translates to:
  /// **'Duruş bildir'**
  String get reportTitle;

  /// Big button that opens the machine picker.
  ///
  /// In tr, this message translates to:
  /// **'Makine seç'**
  String get reportChooseMachine;

  /// Button next to the chosen machine to choose another one.
  ///
  /// In tr, this message translates to:
  /// **'Değiştir'**
  String get reportChangeMachine;

  /// Heading above the reason buttons.
  ///
  /// In tr, this message translates to:
  /// **'Duruş sebebi'**
  String get reportReasonLabel;

  /// No description provided for @reasonMechanical.
  ///
  /// In tr, this message translates to:
  /// **'Mekanik'**
  String get reasonMechanical;

  /// No description provided for @reasonElectrical.
  ///
  /// In tr, this message translates to:
  /// **'Elektrik'**
  String get reasonElectrical;

  /// No description provided for @reasonMaterial.
  ///
  /// In tr, this message translates to:
  /// **'Malzeme'**
  String get reasonMaterial;

  /// No description provided for @reasonQuality.
  ///
  /// In tr, this message translates to:
  /// **'Kalite'**
  String get reasonQuality;

  /// Optional note about the downtime.
  ///
  /// In tr, this message translates to:
  /// **'Açıklama (isteğe bağlı)'**
  String get reportDescription;

  /// Button that saves and sends the report.
  ///
  /// In tr, this message translates to:
  /// **'Duruşu bildir'**
  String get reportSubmit;

  /// Snackbar after a downtime was saved on the phone.
  ///
  /// In tr, this message translates to:
  /// **'Bildirim sıraya alındı. Sonucu aşağıda görünecek.'**
  String get reportSaved;

  /// Heading of the user's latest reports.
  ///
  /// In tr, this message translates to:
  /// **'Son bildirdiklerim'**
  String get reportRecent;

  /// Shown instead of the list when the user has no reports on this phone.
  ///
  /// In tr, this message translates to:
  /// **'Henüz duruş bildirmediniz.'**
  String get reportNoRecent;

  /// No description provided for @syncStatePending.
  ///
  /// In tr, this message translates to:
  /// **'Gönderilmeyi bekliyor'**
  String get syncStatePending;

  /// No description provided for @syncStateAccepted.
  ///
  /// In tr, this message translates to:
  /// **'Bakım ekibine iletildi'**
  String get syncStateAccepted;

  /// No description provided for @syncStateRejected.
  ///
  /// In tr, this message translates to:
  /// **'İletilmedi'**
  String get syncStateRejected;

  /// No description provided for @rejectionAlreadyActive.
  ///
  /// In tr, this message translates to:
  /// **'Bu makinede zaten açık bir duruş var.'**
  String get rejectionAlreadyActive;

  /// No description provided for @rejectionNotAllowed.
  ///
  /// In tr, this message translates to:
  /// **'Bu makine için duruş bildirme yetkiniz yok.'**
  String get rejectionNotAllowed;

  /// No description provided for @rejectionMachineNotFound.
  ///
  /// In tr, this message translates to:
  /// **'Bu makine artık tanımlı değil.'**
  String get rejectionMachineNotFound;

  /// No description provided for @rejectionInvalid.
  ///
  /// In tr, this message translates to:
  /// **'Bildirim kabul edilmedi.'**
  String get rejectionInvalid;

  /// Home page button that opens the active downtimes for technicians.
  ///
  /// In tr, this message translates to:
  /// **'Aktif duruşlar'**
  String get homeActiveDowntimes;

  /// No description provided for @activeTitle.
  ///
  /// In tr, this message translates to:
  /// **'Aktif duruşlar'**
  String get activeTitle;

  /// No description provided for @activeEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Şu an aktif duruş yok.'**
  String get activeEmpty;

  /// No description provided for @activeNoPlant.
  ///
  /// In tr, this message translates to:
  /// **'Bir fabrikaya atanmamışsınız.'**
  String get activeNoPlant;

  /// No description provided for @activeWaiting.
  ///
  /// In tr, this message translates to:
  /// **'Bakımcı bekleniyor'**
  String get activeWaiting;

  /// No description provided for @activeTakenByYou.
  ///
  /// In tr, this message translates to:
  /// **'Siz üstlendiniz'**
  String get activeTakenByYou;

  /// No description provided for @activeTakenByOther.
  ///
  /// In tr, this message translates to:
  /// **'Başka bir teknisyen üstlendi'**
  String get activeTakenByOther;

  /// No description provided for @activeUnknownMachine.
  ///
  /// In tr, this message translates to:
  /// **'Bilinmeyen makine'**
  String get activeUnknownMachine;

  /// How long a machine has been down, from one hour on.
  ///
  /// In tr, this message translates to:
  /// **'{hours} sa {minutes} dk'**
  String activeElapsedHours(int hours, int minutes);

  /// No description provided for @activeTake.
  ///
  /// In tr, this message translates to:
  /// **'Üstlen'**
  String get activeTake;

  /// No description provided for @activeResolve.
  ///
  /// In tr, this message translates to:
  /// **'Çözüldü'**
  String get activeResolve;

  /// No description provided for @activeTaken.
  ///
  /// In tr, this message translates to:
  /// **'Duruş size atandı.'**
  String get activeTaken;

  /// No description provided for @activeTakenByOtherNow.
  ///
  /// In tr, this message translates to:
  /// **'Bu duruşu az önce başka bir teknisyen üstlendi.'**
  String get activeTakenByOtherNow;

  /// No description provided for @activeNoLongerOpen.
  ///
  /// In tr, this message translates to:
  /// **'Bu duruş artık açık değil.'**
  String get activeNoLongerOpen;

  /// No description provided for @activeResolved.
  ///
  /// In tr, this message translates to:
  /// **'Duruş kapatıldı. Makine çalışıyor.'**
  String get activeResolved;

  /// No description provided for @activeResolveTitle.
  ///
  /// In tr, this message translates to:
  /// **'Duruşu kapat'**
  String get activeResolveTitle;

  /// No description provided for @activeResolveNote.
  ///
  /// In tr, this message translates to:
  /// **'Ne yapıldı? (isteğe bağlı)'**
  String get activeResolveNote;

  /// No description provided for @activeResolveConfirm.
  ///
  /// In tr, this message translates to:
  /// **'Kapat'**
  String get activeResolveConfirm;

  /// No description provided for @activeOffline.
  ///
  /// In tr, this message translates to:
  /// **'Çevrimdışı. Liste güncel olmayabilir; üstlenmek ve kapatmak için bağlantı gerekiyor.'**
  String get activeOffline;

  /// No description provided for @syncOfflineNothingKept.
  ///
  /// In tr, this message translates to:
  /// **'Çevrimdışı. Bağlantı gelene kadar bilgiler güncel olmayabilir.'**
  String get syncOfflineNothingKept;

  /// No description provided for @reportCancel.
  ///
  /// In tr, this message translates to:
  /// **'İptal et'**
  String get reportCancel;

  /// No description provided for @reportCancelTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bildirimi iptal et'**
  String get reportCancelTitle;

  /// No description provided for @reportCancelMessage.
  ///
  /// In tr, this message translates to:
  /// **'Bu bildirim yanlışlıkla mı yapıldı? İptal edilirse bakım ekibinin listesinden kalkar.'**
  String get reportCancelMessage;

  /// No description provided for @reportCancelConfirm.
  ///
  /// In tr, this message translates to:
  /// **'İptal et'**
  String get reportCancelConfirm;

  /// No description provided for @reportCancelReason.
  ///
  /// In tr, this message translates to:
  /// **'Yanlışlıkla bildirildi'**
  String get reportCancelReason;

  /// No description provided for @reportCancelled.
  ///
  /// In tr, this message translates to:
  /// **'İptal edildi'**
  String get reportCancelled;

  /// No description provided for @reportCancelDone.
  ///
  /// In tr, this message translates to:
  /// **'Bildirim iptal edildi.'**
  String get reportCancelDone;

  /// No description provided for @reportCancelTooLate.
  ///
  /// In tr, this message translates to:
  /// **'Bu duruş artık iptal edilemez; bir teknisyen üstlenmiş olabilir.'**
  String get reportCancelTooLate;

  /// No description provided for @pushOpen.
  ///
  /// In tr, this message translates to:
  /// **'Aç'**
  String get pushOpen;

  /// No description provided for @reportInProgress.
  ///
  /// In tr, this message translates to:
  /// **'Bakım teknisyeni müdahale ediyor'**
  String get reportInProgress;

  /// No description provided for @reportResolved.
  ///
  /// In tr, this message translates to:
  /// **'Çözüldü, makine çalışıyor'**
  String get reportResolved;

  /// No description provided for @homeDowntimeHistory.
  ///
  /// In tr, this message translates to:
  /// **'Duruş geçmişi'**
  String get homeDowntimeHistory;

  /// No description provided for @historyTitle.
  ///
  /// In tr, this message translates to:
  /// **'Duruş geçmişi'**
  String get historyTitle;

  /// No description provided for @historyLastWeek.
  ///
  /// In tr, this message translates to:
  /// **'Son 7 gün'**
  String get historyLastWeek;

  /// No description provided for @historyLastMonth.
  ///
  /// In tr, this message translates to:
  /// **'Son 30 gün'**
  String get historyLastMonth;

  /// No description provided for @historyAllStates.
  ///
  /// In tr, this message translates to:
  /// **'Tüm durumlar'**
  String get historyAllStates;

  /// No description provided for @historyResolved.
  ///
  /// In tr, this message translates to:
  /// **'Çözüldü'**
  String get historyResolved;

  /// No description provided for @historyCancelled.
  ///
  /// In tr, this message translates to:
  /// **'İptal edildi'**
  String get historyCancelled;

  /// No description provided for @historyInProgress.
  ///
  /// In tr, this message translates to:
  /// **'Müdahalede'**
  String get historyInProgress;

  /// No description provided for @historyEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Bu filtrelere uyan duruş yok.'**
  String get historyEmpty;

  /// No description provided for @historyWaiting.
  ///
  /// In tr, this message translates to:
  /// **'Bekliyor'**
  String get historyWaiting;

  /// No description provided for @historyOnlyResolved.
  ///
  /// In tr, this message translates to:
  /// **'Çözülenler'**
  String get historyOnlyResolved;

  /// No description provided for @historyOnlyCancelled.
  ///
  /// In tr, this message translates to:
  /// **'İptal edilenler'**
  String get historyOnlyCancelled;

  /// No description provided for @historyPeriodTitle.
  ///
  /// In tr, this message translates to:
  /// **'Dönem'**
  String get historyPeriodTitle;

  /// No description provided for @historyStatusTitle.
  ///
  /// In tr, this message translates to:
  /// **'Durum'**
  String get historyStatusTitle;

  /// No description provided for @historyMachineTitle.
  ///
  /// In tr, this message translates to:
  /// **'Makine seç'**
  String get historyMachineTitle;

  /// No description provided for @historyMachineSearch.
  ///
  /// In tr, this message translates to:
  /// **'Makine ara'**
  String get historyMachineSearch;

  /// No description provided for @historyNoMachine.
  ///
  /// In tr, this message translates to:
  /// **'Bu adla makine yok.'**
  String get historyNoMachine;

  /// No description provided for @historyToday.
  ///
  /// In tr, this message translates to:
  /// **'Bugün'**
  String get historyToday;

  /// No description provided for @historyYesterday.
  ///
  /// In tr, this message translates to:
  /// **'Dün'**
  String get historyYesterday;

  /// How long a resolved downtime lasted, under a minute.
  ///
  /// In tr, this message translates to:
  /// **'{seconds} sn'**
  String historySeconds(int seconds);

  /// How long a resolved downtime lasted, under an hour.
  ///
  /// In tr, this message translates to:
  /// **'{minutes} dk {seconds} sn'**
  String historyMinutesSeconds(int minutes, int seconds);

  /// How long a resolved downtime lasted, in whole minutes.
  ///
  /// In tr, this message translates to:
  /// **'{minutes} dk'**
  String historyMinutes(int minutes);

  /// No description provided for @machineMttr.
  ///
  /// In tr, this message translates to:
  /// **'Ortalama onarım süresi (MTTR)'**
  String get machineMttr;

  /// How many resolved downtimes the MTTR is based on.
  ///
  /// In tr, this message translates to:
  /// **'{count} çözülen duruş'**
  String machineMttrBasis(int count);

  /// No description provided for @machineMttrNone.
  ///
  /// In tr, this message translates to:
  /// **'Bu dönemde çözülen duruş yok.'**
  String get machineMttrNone;

  /// No description provided for @machineMttrFailed.
  ///
  /// In tr, this message translates to:
  /// **'Onarım süresi yüklenemedi.'**
  String get machineMttrFailed;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
