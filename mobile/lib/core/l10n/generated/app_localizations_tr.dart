// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appTitle => 'Yalın Üretim Asistanı';

  @override
  String get commonRetry => 'Tekrar dene';

  @override
  String get commonLoading => 'Yükleniyor…';

  @override
  String get errorGenericTitle => 'Bir şeyler ters gitti';

  @override
  String get errorGenericMessage =>
      'İşlem tamamlanamadı. Lütfen biraz sonra tekrar deneyin.';

  @override
  String get emptyGenericMessage => 'Burada henüz bir şey yok.';

  @override
  String get homeEmptyMessage => 'Ekranlar yakında burada olacak.';

  @override
  String get loginTitle => 'Giriş';

  @override
  String get notFoundTitle => 'Sayfa bulunamadı';

  @override
  String get notFoundMessage => 'Aradığınız sayfa mevcut değil.';

  @override
  String get commonGoHome => 'Ana sayfaya dön';

  @override
  String get errorNetwork =>
      'Sunucuya ulaşılamıyor. İnternet bağlantınızı kontrol edin.';

  @override
  String get errorUnauthorized =>
      'Oturumunuzun süresi doldu. Lütfen tekrar giriş yapın.';

  @override
  String get errorForbidden => 'Bu işlem için yetkiniz yok.';

  @override
  String get errorNotFound => 'Aradığınız kayıt bulunamadı.';

  @override
  String get errorConflict =>
      'Bu kayıt başka biri tarafından değiştirildi. Lütfen güncel hâlini kontrol edin.';

  @override
  String get errorValidation => 'Lütfen işaretli alanları kontrol edin.';

  @override
  String get serverStatusTitle => 'Sunucu bağlantısı';

  @override
  String get serverStatusChecking => 'Kontrol ediliyor…';

  @override
  String get serverStatusOnline => 'Bağlı';

  @override
  String get serverStatusDegraded => 'Bağlı, bazı servisler yavaş çalışıyor';

  @override
  String get serverStatusRefresh => 'Yeniden kontrol et';

  @override
  String get splashChecking => 'Oturum kontrol ediliyor…';

  @override
  String homeWelcome(String name) {
    return 'Hoş geldin, $name';
  }

  @override
  String get homeSignOut => 'Çıkış yap';

  @override
  String get loginSubtitle => 'Devam etmek için hesabınızla giriş yapın.';

  @override
  String get loginUserName => 'Kullanıcı adı';

  @override
  String get loginPassword => 'Şifre';

  @override
  String get loginSubmit => 'Giriş yap';

  @override
  String get loginInvalidCredentials => 'Kullanıcı adı veya şifre hatalı.';

  @override
  String get fieldRequired => 'Bu alan zorunludur.';

  @override
  String get errorRateLimited =>
      'Çok fazla deneme yapıldı. Lütfen bir dakika sonra tekrar deneyin.';

  @override
  String get changePasswordTitle => 'Şifrenizi değiştirin';

  @override
  String get changePasswordRequiredInfo =>
      'Hesabınızın şifresini bir yönetici belirledi. Devam etmek için kendi şifrenizi belirleyin.';

  @override
  String get changePasswordCurrent => 'Mevcut şifre';

  @override
  String get changePasswordNew => 'Yeni şifre';

  @override
  String get changePasswordConfirm => 'Yeni şifre (tekrar)';

  @override
  String get changePasswordSubmit => 'Şifreyi değiştir';

  @override
  String changePasswordTooShort(int min) {
    return 'Şifre en az $min karakter olmalı.';
  }

  @override
  String get changePasswordSameAsCurrent =>
      'Yeni şifre mevcut şifreden farklı olmalı.';

  @override
  String get changePasswordMismatch => 'Şifreler eşleşmiyor.';

  @override
  String get changePasswordWrongCurrent => 'Mevcut şifre hatalı.';

  @override
  String get forbiddenTitle => 'Bu sayfaya erişiminiz yok';

  @override
  String get forbiddenMessage =>
      'Bu sayfa rolünüz için açık değil. Gerekli olduğunu düşünüyorsanız yöneticinize başvurun.';

  @override
  String homeRole(String role) {
    return 'Rolünüz: $role';
  }

  @override
  String get homeManageUsers => 'Kullanıcıları yönet';

  @override
  String get roleOperator => 'Operatör';

  @override
  String get roleSupervisor => 'Şef';

  @override
  String get roleTechnician => 'Bakım Teknisyeni';

  @override
  String get roleManager => 'Yönetici';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get usersTitle => 'Kullanıcılar';

  @override
  String get usersSearchHint => 'Ad veya kullanıcı adıyla ara';

  @override
  String get usersAll => 'Tümü';

  @override
  String get usersActive => 'Aktif';

  @override
  String get usersInactive => 'Pasif';

  @override
  String get usersAllRoles => 'Tüm roller';

  @override
  String get usersEmpty => 'Bu filtrelere uyan kullanıcı yok.';

  @override
  String get usersTemporaryPassword =>
      'Geçici şifre: ilk girişte değiştirilecek';

  @override
  String get usersNew => 'Yeni kullanıcı';

  @override
  String get usersCreated => 'Kullanıcı oluşturuldu.';

  @override
  String get userFormFullName => 'Ad soyad';

  @override
  String get userFormTemporaryPassword => 'Geçici şifre';

  @override
  String get userFormPasswordInfo =>
      'Kullanıcı ilk girişte bu şifreyi kendi şifresiyle değiştirecek. Şifreyi kendisine güvenli bir yoldan iletin.';

  @override
  String get userFormRole => 'Rol';

  @override
  String get userFormPlant => 'Fabrika';

  @override
  String get userFormAllPlants => 'Tüm fabrikalar (sistem yöneticisi)';

  @override
  String get userFormLine => 'Hat';

  @override
  String get userFormLinesFailed => 'Hatlar yüklenemedi.';

  @override
  String get userFormUserNameInvalid =>
      'Yalnızca harf, rakam, nokta, alt çizgi ve tire kullanılabilir.';

  @override
  String get userFormUserNameTaken => 'Bu kullanıcı adı zaten kullanılıyor.';

  @override
  String get userFormOutsideScope =>
      'Yalnızca kendi fabrikanızın kullanıcılarını yönetebilirsiniz.';

  @override
  String get userFormSubmit => 'Kullanıcıyı oluştur';

  @override
  String get commonCancel => 'Vazgeç';

  @override
  String get userDetailTitle => 'Kullanıcı';

  @override
  String get userDetailTemporaryPassword => 'Geçici şifre';

  @override
  String get userDetailSelfInfo =>
      'Bu sizin hesabınız. Kendi hesabınızı buradan pasif yapamaz, şifrenizi buradan sıfırlayamazsınız.';

  @override
  String get userDetailAccountSection => 'Hesap durumu';

  @override
  String get userDetailActiveInfo =>
      'Hesap aktif. Pasif yapılırsa kullanıcı giriş yapamaz ve açık oturumları kapanır.';

  @override
  String get userDetailInactiveInfo =>
      'Hesap pasif. Kullanıcı giriş yapamıyor.';

  @override
  String get userDetailDeactivate => 'Pasif yap';

  @override
  String get userDetailActivate => 'Aktif yap';

  @override
  String get userDetailDeactivateTitle => 'Kullanıcı pasif yapılsın mı?';

  @override
  String userDetailDeactivateMessage(String name) {
    return '$name artık giriş yapamayacak ve tüm cihazlardaki oturumları kapanacak.';
  }

  @override
  String get userDetailPasswordSection => 'Şifre';

  @override
  String get userDetailPasswordInfo =>
      'Kullanıcı şifresini unuttuysa yeni bir geçici şifre verin. Tüm cihazlardaki oturumları kapanır ve ilk girişte şifresini değiştirmesi istenir.';

  @override
  String get userDetailResetPassword => 'Geçici şifre ver';

  @override
  String get userDetailResetPasswordTitle => 'Yeni geçici şifre';

  @override
  String get userDetailResetPasswordSubmit => 'Şifreyi ver';

  @override
  String get userDetailActivated => 'Kullanıcı aktif yapıldı.';

  @override
  String get userDetailDeactivated => 'Kullanıcı pasif yapıldı.';

  @override
  String get userDetailPasswordReset =>
      'Geçici şifre verildi. Kullanıcıya güvenli bir yoldan iletin.';

  @override
  String get userFormPlantsFailed => 'Fabrikalar yüklenemedi.';

  @override
  String get userDetailAccessSection => 'Erişim';

  @override
  String userDetailAccessInfo(String role) {
    return 'Rol: $role. Rol, fabrika veya hat değişince kullanıcının tüm oturumları kapanır.';
  }

  @override
  String get userDetailEditAccess => 'Erişimi değiştir';

  @override
  String get userDetailAccessChanged => 'Erişim güncellendi.';

  @override
  String get editAccessInfo =>
      'Kaydettiğinizde kullanıcının tüm cihazlardaki oturumları kapanır; yeni yetkileriyle tekrar giriş yapması gerekir.';

  @override
  String get editAccessSave => 'Kaydet';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profilePasswordSection => 'Şifre';

  @override
  String get profilePasswordInfo =>
      'Şifrenizi değiştirdiğinizde diğer cihazlardaki oturumlarınız kapanır; bu cihazda oturumunuz açık kalır.';

  @override
  String get profileChangePassword => 'Şifremi değiştir';

  @override
  String get profilePasswordChanged => 'Şifreniz değiştirildi.';

  @override
  String get homeManageOrganization => 'Organizasyonu yönet';

  @override
  String get organizationTitle => 'Organizasyon';

  @override
  String get organizationAddDepartment => 'Bölüm ekle';

  @override
  String get organizationAddLine => 'Hat ekle';

  @override
  String get organizationAddMachine => 'Makine ekle';

  @override
  String get organizationRename => 'Yeniden adlandır';

  @override
  String get organizationName => 'Ad';

  @override
  String get organizationMachineCode => 'Makine kodu';

  @override
  String get organizationCodeInvalid =>
      'Yalnızca harf, rakam ve tire kullanılabilir.';

  @override
  String organizationLineCount(int count) {
    return '$count hat';
  }

  @override
  String organizationMachineCount(int count) {
    return '$count makine';
  }

  @override
  String get organizationNoPlants => 'Henüz fabrika yok.';

  @override
  String get organizationNoDepartments => 'Bu fabrikada henüz bölüm yok.';

  @override
  String get organizationNoLines => 'Henüz hat yok.';

  @override
  String get organizationNoMachines => 'Henüz makine yok.';

  @override
  String get organizationSaved => 'Kaydedildi.';

  @override
  String get organizationConflict =>
      'Bu ad veya kod burada zaten kullanılıyor.';

  @override
  String get machineTitle => 'Makine';

  @override
  String get machineLabelInfo =>
      'Bu QR kodu makinenin üzerine yapıştırılır. Operatör duruş bildirirken kodu okutarak makineyi seçer.';

  @override
  String get machineShareLabel => 'Etiketi paylaş';

  @override
  String get machineShareFailed => 'Etiket paylaşılamadı.';

  @override
  String get machineRegenerate => 'Yeni QR üret';

  @override
  String get machineRegenerateTitle => 'Yeni QR kodu üretilsin mi?';

  @override
  String get machineRegenerateMessage =>
      'Eski etiket hemen çalışmaz hâle gelir. Yeni etiketi yazdırıp makinedeki etiketin yerine yapıştırmanız gerekir.';

  @override
  String get machineRegenerated =>
      'Yeni QR kodu üretildi. Etiketi yenilemeyi unutmayın.';

  @override
  String get syncOffline =>
      'Çevrimdışı. Yaptıklarınız bu cihazda saklanıyor ve bağlantı gelince gönderilecek.';

  @override
  String syncOfflineWaiting(int count) {
    return 'Çevrimdışı. $count işlem gönderilmeyi bekliyor; bağlantı gelince otomatik gönderilecek.';
  }

  @override
  String syncSending(int count) {
    return '$count işlem gönderiliyor…';
  }

  @override
  String get profileSignOutPendingTitle => 'Gönderilmemiş işlemler var';

  @override
  String profileSignOutPendingMessage(int count) {
    return '$count işleminiz henüz sunucuya ulaşmadı. Çıkış yaparsanız bu hesapla tekrar giriş yapana kadar gönderilmeyecek.';
  }

  @override
  String get profileSignOutPendingConfirm => 'Yine de çık';

  @override
  String get machinePickerTitle => 'Makine seç';

  @override
  String get machinePickerScan => 'QR etiketini okut';

  @override
  String get machinePickerSearch => 'Makine adı veya kodu';

  @override
  String get machinePickerNoLine =>
      'Size bir hat atanmamış. Makinenin QR etiketini okutun.';

  @override
  String get machinePickerNoMatch => 'Aramayla eşleşen makine yok.';

  @override
  String get machinePickerNotLabel => 'Bu bir makine etiketi değil.';

  @override
  String get machinePickerUnknownMachine => 'Bu etiketin makinesi bulunamadı.';

  @override
  String get qrScannerTitle => 'QR okut';

  @override
  String get qrScannerHint => 'Kamerayı makinenin QR etiketine tutun.';

  @override
  String get homeReportDowntime => 'Duruş bildir';

  @override
  String get reportTitle => 'Duruş bildir';

  @override
  String get reportChooseMachine => 'Makine seç';

  @override
  String get reportChangeMachine => 'Değiştir';

  @override
  String get reportReasonLabel => 'Duruş sebebi';

  @override
  String get reasonMechanical => 'Mekanik';

  @override
  String get reasonElectrical => 'Elektrik';

  @override
  String get reasonMaterial => 'Malzeme';

  @override
  String get reasonQuality => 'Kalite';

  @override
  String get reportDescription => 'Açıklama (isteğe bağlı)';

  @override
  String get reportSubmit => 'Duruşu bildir';

  @override
  String get reportSaved => 'Bildirim sıraya alındı. Sonucu aşağıda görünecek.';

  @override
  String get reportRecent => 'Son bildirdiklerim';

  @override
  String get reportNoRecent => 'Henüz duruş bildirmediniz.';

  @override
  String get syncStatePending => 'Gönderilmeyi bekliyor';

  @override
  String get syncStateAccepted => 'Bakım ekibine iletildi';

  @override
  String get syncStateRejected => 'İletilmedi';

  @override
  String get rejectionAlreadyActive => 'Bu makinede zaten açık bir duruş var.';

  @override
  String get rejectionNotAllowed =>
      'Bu makine için duruş bildirme yetkiniz yok.';

  @override
  String get rejectionMachineNotFound => 'Bu makine artık tanımlı değil.';

  @override
  String get rejectionInvalid => 'Bildirim kabul edilmedi.';

  @override
  String get homeActiveDowntimes => 'Aktif duruşlar';

  @override
  String get activeTitle => 'Aktif duruşlar';

  @override
  String get activeEmpty => 'Şu an aktif duruş yok.';

  @override
  String get activeNoPlant => 'Bir fabrikaya atanmamışsınız.';

  @override
  String get activeWaiting => 'Bakımcı bekleniyor';

  @override
  String get activeTakenByYou => 'Siz üstlendiniz';

  @override
  String get activeTakenByOther => 'Başka bir teknisyen üstlendi';

  @override
  String get activeUnknownMachine => 'Bilinmeyen makine';

  @override
  String activeElapsedHours(int hours, int minutes) {
    return '$hours sa $minutes dk';
  }

  @override
  String get activeTake => 'Üstlen';

  @override
  String get activeResolve => 'Çözüldü';

  @override
  String get activeTaken => 'Duruş size atandı.';

  @override
  String get activeTakenByOtherNow =>
      'Bu duruşu az önce başka bir teknisyen üstlendi.';

  @override
  String get activeNoLongerOpen => 'Bu duruş artık açık değil.';

  @override
  String get activeResolved => 'Duruş kapatıldı. Makine çalışıyor.';

  @override
  String get activeResolveTitle => 'Duruşu kapat';

  @override
  String get activeResolveNote => 'Ne yapıldı? (isteğe bağlı)';

  @override
  String get activeResolveConfirm => 'Kapat';

  @override
  String get activeOffline =>
      'Çevrimdışı. Liste güncel olmayabilir; üstlenmek ve kapatmak için bağlantı gerekiyor.';

  @override
  String get syncOfflineNothingKept =>
      'Çevrimdışı. Bağlantı gelene kadar bilgiler güncel olmayabilir.';

  @override
  String get reportCancel => 'İptal et';

  @override
  String get reportCancelTitle => 'Bildirimi iptal et';

  @override
  String get reportCancelMessage =>
      'Bu bildirim yanlışlıkla mı yapıldı? İptal edilirse bakım ekibinin listesinden kalkar.';

  @override
  String get reportCancelConfirm => 'İptal et';

  @override
  String get reportCancelReason => 'Yanlışlıkla bildirildi';

  @override
  String get reportCancelled => 'İptal edildi';

  @override
  String get reportCancelDone => 'Bildirim iptal edildi.';

  @override
  String get reportCancelTooLate =>
      'Bu duruş artık iptal edilemez; bir teknisyen üstlenmiş olabilir.';

  @override
  String get pushOpen => 'Aç';

  @override
  String get reportInProgress => 'Bakım teknisyeni müdahale ediyor';

  @override
  String get reportResolved => 'Çözüldü, makine çalışıyor';

  @override
  String get homeDowntimeHistory => 'Duruş geçmişi';

  @override
  String get historyTitle => 'Duruş geçmişi';

  @override
  String get historyLastWeek => 'Son 7 gün';

  @override
  String get historyLastMonth => 'Son 30 gün';

  @override
  String get historyAllStates => 'Tüm durumlar';

  @override
  String get historyResolved => 'Çözüldü';

  @override
  String get historyCancelled => 'İptal edildi';

  @override
  String get historyInProgress => 'Müdahalede';

  @override
  String get historyEmpty => 'Bu filtrelere uyan duruş yok.';

  @override
  String get historyWaiting => 'Bekliyor';

  @override
  String get historyOnlyResolved => 'Çözülenler';

  @override
  String get historyOnlyCancelled => 'İptal edilenler';

  @override
  String get historyPeriodTitle => 'Dönem';

  @override
  String get historyStatusTitle => 'Durum';

  @override
  String get historyMachineTitle => 'Makine seç';

  @override
  String get historyMachineSearch => 'Makine ara';

  @override
  String get historyNoMachine => 'Bu adla makine yok.';

  @override
  String get historyToday => 'Bugün';

  @override
  String get historyYesterday => 'Dün';

  @override
  String historySeconds(int seconds) {
    return '$seconds sn';
  }

  @override
  String historyMinutesSeconds(int minutes, int seconds) {
    return '$minutes dk $seconds sn';
  }

  @override
  String historyMinutes(int minutes) {
    return '$minutes dk';
  }

  @override
  String get machineMttr => 'Ortalama onarım süresi (MTTR)';

  @override
  String machineMttrBasis(int count) {
    return '$count çözülen duruş';
  }

  @override
  String get machineMttrNone => 'Bu dönemde çözülen duruş yok.';

  @override
  String get machineMttrFailed => 'Onarım süresi yüklenemedi.';
}
