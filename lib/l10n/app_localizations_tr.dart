// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appName => 'InkFlow';

  @override
  String get appSubtitle => 'Dövme Stüdyosu Yönetimi';

  @override
  String get signIn => 'Giriş Yap';

  @override
  String get signUp => 'Kayıt Ol';

  @override
  String get signOut => 'Çıkış Yap';

  @override
  String get email => 'E-posta';

  @override
  String get password => 'Şifre';

  @override
  String get confirmPassword => 'Şifre Tekrar';

  @override
  String get noAccountPrompt => 'Hesabınız yok mu? ';

  @override
  String get hasAccountPrompt => 'Zaten hesabınız var mı? ';

  @override
  String get createYourAccount => 'Hesabınızı oluşturun';

  @override
  String get validationEmailRequired => 'E-posta adresi gerekli';

  @override
  String get validationEmailInvalid => 'Geçerli bir e-posta adresi girin';

  @override
  String get validationPasswordRequired => 'Şifre gerekli';

  @override
  String get validationPasswordTooShort => 'Şifre en az 6 karakter olmalı';

  @override
  String get validationConfirmPasswordRequired => 'Şifre tekrarı gerekli';

  @override
  String get validationPasswordsDoNotMatch => 'Şifreler eşleşmiyor';

  @override
  String get errorSignInFailed => 'Giriş başarısız. Lütfen tekrar deneyin.';

  @override
  String get errorSignUpFailed => 'Kayıt başarısız. Lütfen tekrar deneyin.';

  @override
  String get errorSignOutFailed => 'Çıkış yapılamadı. Lütfen tekrar deneyin.';

  @override
  String get errorInvalidCredentials => 'E-posta veya şifre hatalı.';

  @override
  String get errorEmailNotConfirmed =>
      'E-posta adresiniz henüz doğrulanmamış. Lütfen gelen kutunuzu kontrol edin.';

  @override
  String get errorUserAlreadyRegistered => 'Bu e-posta adresi zaten kayıtlı.';

  @override
  String get errorPasswordTooShort =>
      'Şifre çok kısa. En az 6 karakter olmalıdır.';

  @override
  String get errorUnexpected => 'Beklenmeyen bir hata oluştu.';

  @override
  String get forgotPassword => 'Şifremi unuttum';

  @override
  String get resetPasswordTitle => 'Şifre Sıfırlama';

  @override
  String get resetPasswordEmailPrompt =>
      'E-posta adresinizi girin, size bir doğrulama kodu gönderelim.';

  @override
  String get resetPasswordSendCode => 'Kod Gönder';

  @override
  String resetPasswordCodePrompt(String email) {
    return '$email adresine bir doğrulama kodu gönderdik. Kodu ve yeni şifrenizi aşağıya girin.';
  }

  @override
  String get resetPasswordCode => 'Doğrulama kodu';

  @override
  String get resetPasswordNewPassword => 'Yeni şifre';

  @override
  String get resetPasswordSubmit => 'Şifreyi Güncelle';

  @override
  String get resetPasswordBackToSignIn => 'Girişe dön';

  @override
  String get validationCodeRequired => 'Doğrulama kodu gerekli';

  @override
  String get validationCodeInvalid => 'Kodu e-postadaki haliyle girin';

  @override
  String get errorResetRequestFailed =>
      'Kod gönderilemedi. Lütfen tekrar deneyin.';

  @override
  String get errorResetCodeInvalid => 'Kod geçersiz veya süresi dolmuş.';

  @override
  String get errorResetFailed =>
      'Şifreniz güncellenemedi. Lütfen tekrar deneyin.';

  @override
  String get errorSamePassword =>
      'Bu zaten mevcut şifreniz, bu yüzden bir değişiklik yapılmadı. Oturumunuz açıldı.';

  @override
  String get notificationChannelName => 'Randevu talepleri';

  @override
  String get notificationChannelDescription =>
      'Stüdyonuza gelen yeni randevu taleplerinin bildirimleri.';

  @override
  String get homeTitle => 'Ana Ekran';

  @override
  String get homeWelcome => 'Hoş geldiniz';

  @override
  String get navCalendar => 'Takvim';

  @override
  String get navCustomers => 'Müşteriler';

  @override
  String get navInbox => 'Talepler';

  @override
  String get navInventory => 'Envanter';

  @override
  String get navFinance => 'Kasa';

  @override
  String get navSettings => 'Ayarlar';

  @override
  String get settingsLogout => 'Çıkış Yap';

  @override
  String get searchCustomers => 'Müşteri Ara...';

  @override
  String get addCustomer => 'Yeni Müşteri Ekle';

  @override
  String get name => 'Ad';

  @override
  String get phone => 'Telefon';

  @override
  String get save => 'Kaydet';

  @override
  String get cancel => 'İptal';

  @override
  String get noCustomersFound => 'Müşteri bulunamadı.';

  @override
  String get validationNameRequired => 'Ad alanı zorunludur';

  @override
  String get customerAdded => 'Müşteri başarıyla eklendi.';

  @override
  String get customerUpdated => 'Müşteri başarıyla güncellendi.';

  @override
  String get customerDeleted => 'Müşteri silindi.';

  @override
  String get appointments => 'Randevular';

  @override
  String get addAppointment => 'Randevu Ekle';

  @override
  String get selectTime => 'Saat Seç';

  @override
  String get status => 'Durum';

  @override
  String get notes => 'Açıklama / Notlar';

  @override
  String get selectCustomer => 'Müşteri Seçin';

  @override
  String get statusPending => 'Bekliyor';

  @override
  String get statusConfirmed => 'Onaylandı';

  @override
  String get statusCancelled => 'İptal Edildi';

  @override
  String get statusCompleted => 'Tamamlandı';

  @override
  String get statusNoShow => 'Gelmedi';

  @override
  String get noAppointmentsToday => 'Bu güne ait randevu bulunmamaktadır.';

  @override
  String get validationCustomerRequired => 'Lütfen bir müşteri seçin';

  @override
  String get validationTimeRequired => 'Lütfen bir saat seçin';

  @override
  String get appointmentAdded => 'Randevu başarıyla eklendi.';

  @override
  String get appointmentStatusUpdated => 'Randevu durumu güncellendi.';

  @override
  String get appointmentDeleted => 'Randevu iptal edildi.';

  @override
  String get appointmentDeleteOrCancel => 'Sil / İptal Et';

  @override
  String get questionAdult => '18 yaşından büyüğüm.';

  @override
  String get questionBloodDisease =>
      'Kan yoluyla bulaşan bir hastalığım (Hepatit, HIV vb.) yoktur.';

  @override
  String get questionSkinDisease =>
      'Diyabet, keloid veya herhangi bir cilt alerjim yoktur.';

  @override
  String get questionSterile =>
      'Kullanılan malzemelerin steril olduğunu onaylıyorum.';

  @override
  String get signature => 'İmza';

  @override
  String get clearSignature => 'İmzayı Temizle';

  @override
  String get confirmAndSubmit => 'Onayla ve Gönder';

  @override
  String get consentValidationSignatureRequired =>
      'Lütfen formun altına imzanızı atın.';

  @override
  String get consentFormSaved => 'Onam formu başarıyla kaydedildi.';

  @override
  String get noNewRequests => 'Yeni istek yok.';

  @override
  String get notSpecified => 'Belirtilmedi';

  @override
  String get preferredDate => 'Tercih Edilen Tarih';

  @override
  String get tattooDescription => 'Dövme Açıklaması';

  @override
  String get approve => 'Onayla';

  @override
  String get decline => 'Reddet';

  @override
  String get inventory => 'Envanter';

  @override
  String get addInk => 'Ürün Ekle';

  @override
  String get brand => 'Marka';

  @override
  String get itemName => 'Ürün Adı';

  @override
  String get lotNumber => 'LOT Numarası';

  @override
  String get expirationDate => 'Son Kullanma Tarihi';

  @override
  String get hexColor => 'Renk Kodu (Hex)';

  @override
  String get finance => 'Kasa';

  @override
  String get monthlyRevenue => 'Aylık Ciro';

  @override
  String get paymentHistory => 'Ödeme Geçmişi';

  @override
  String get takePayment => 'Ödeme Al';

  @override
  String get selectUsedInks => 'Kullanılan Boyaları Seç';

  @override
  String get amount => 'Miktar';

  @override
  String get paymentType => 'Ödeme Türü';

  @override
  String get paymentMethod => 'Ödeme Yöntemi';

  @override
  String get fullPayment => 'Tam Ödeme';

  @override
  String get deposit => 'Kaparo';

  @override
  String get cash => 'Nakit';

  @override
  String get creditCard => 'Kredi Kartı';

  @override
  String get bankTransfer => 'Havale / EFT';

  @override
  String get paymentAddMethod => 'Başka yöntem ekle';

  @override
  String get paymentRemoveMethod => 'Bu yöntemi kaldır';

  @override
  String get paymentSplitTotal => 'Toplam';

  @override
  String get paymentByMethod => 'Yönteme göre';

  @override
  String get retry => 'Tekrar Dene';

  @override
  String get validationExpirationDateRequired =>
      'Lütfen bir son kullanma tarihi seçin';

  @override
  String get subscriptionCheckFailed =>
      'Aboneliğiniz doğrulanamadı. Lütfen bağlantınızı kontrol edip tekrar deneyin.';

  @override
  String get paywallTitle => 'InkFlow Pro';

  @override
  String get paywallHeadline => 'Stüdyonuzun tüm potansiyelini açığa çıkarın';

  @override
  String get paywallFeatureAppointments => 'Sınırsız randevu ve müşteri';

  @override
  String get paywallFeatureConsent => 'E-imzalı dijital onam formları';

  @override
  String get paywallFeatureInventory => 'Mürekkep envanteri, lot ve SKT takibi';

  @override
  String get paywallFeatureFinance => 'Ödemeler ve finans özeti';

  @override
  String get paywallMonthly => 'Aylık';

  @override
  String get paywallYearly => 'Yıllık';

  @override
  String get paywallBestValue => 'En avantajlı';

  @override
  String get paywallPriceAtCheckout => 'Fiyat ödeme adımında gösterilir';

  @override
  String get paywallSubscribe => 'Abone Ol';

  @override
  String get paywallRestore => 'Satın Alımları Geri Yükle';

  @override
  String get paywallTerms => 'Kullanım Koşulları';

  @override
  String get paywallPrivacy => 'Gizlilik Politikası';

  @override
  String get paywallErrorStoreNotConfigured =>
      'Mağaza bu sürümde kullanılamıyor.';

  @override
  String get paywallErrorPurchaseFailed =>
      'Satın alma başarısız oldu. Lütfen tekrar deneyin.';

  @override
  String get paywallErrorRestoreFailed =>
      'Geri yükleme başarısız oldu. Lütfen tekrar deneyin.';

  @override
  String get paywallErrorNothingToRestore =>
      'Geri yüklenecek aktif abonelik bulunamadı.';

  @override
  String get settingsAccount => 'Hesap';

  @override
  String get settingsStudio => 'Stüdyo';

  @override
  String get settingsStudioName => 'Stüdyo Adı';

  @override
  String get settingsStudioLoadFailed => 'Stüdyo bilgisi yüklenemedi';

  @override
  String get settingsStudioUpdateFailed =>
      'Stüdyo bilgisi güncellenemedi. Lütfen tekrar deneyin.';

  @override
  String get settingsSubscription => 'Abonelik';

  @override
  String get settingsSubscriptionStatus => 'Durum';

  @override
  String get settingsSubscriptionActive => 'Aktif';

  @override
  String get settingsSubscriptionExpired => 'Süresi Doldu';

  @override
  String settingsSubscriptionTrial(int days) {
    return 'Deneme — $days gün kaldı';
  }

  @override
  String get settingsLanguage => 'Dil';

  @override
  String get settingsLanguageAutomatic => 'Otomatik (cihaz dili)';

  @override
  String get languageTurkish => 'Türkçe';

  @override
  String get languageEnglish => 'English';

  @override
  String get settingsCurrency => 'Para Birimi';

  @override
  String get currencyTRY => 'Türk Lirası';

  @override
  String get currencyUSD => 'Amerikan Doları';

  @override
  String get currencyEUR => 'Euro';

  @override
  String get settingsAppearance => 'Görünüm';

  @override
  String get settingsTheme => 'Tema';

  @override
  String get themeSystem => 'Otomatik (cihaz ayarı)';

  @override
  String get themeLight => 'Açık';

  @override
  String get themeDark => 'Koyu';

  @override
  String get settingsBookingLink => 'Genel Randevu Linki';

  @override
  String get bookingLinkExplain =>
      'Bu linki paylaşın, müşteriler randevu talebini kendileri oluştursun. Instagram biyografisinde iyi çalışıyor; QR kod ise dükkânda veya kartvizitte işe yarıyor.';

  @override
  String get bookingChannelPrompt => 'Nerede paylaşacaksınız?';

  @override
  String get bookingChannelGeneral => 'Genel';

  @override
  String get bookingChannelInstagram => 'Instagram';

  @override
  String get bookingChannelWhatsapp => 'WhatsApp';

  @override
  String get bookingChannelQr => 'QR kod';

  @override
  String inboxSourceLabel(String source) {
    return '$source üzerinden';
  }

  @override
  String get bookingLinkCopyForBio => 'Linki kopyala';

  @override
  String get bookingLinkShare => 'Paylaş';

  @override
  String bookingLinkShareText(String studio, String url) {
    return '$studio için randevu alın: $url';
  }

  @override
  String get settingsBookingLinkCopied => 'Randevu linki panoya kopyalandı';

  @override
  String get customersAnonymizeDialogTitle => 'Kişisel Verileri Sil';

  @override
  String customersAnonymizeDialogBody(String name) {
    return 'Bu işlem $name adlı müşterinin adını, e-postasını ve telefon numarasını kalıcı olarak siler (KVKK/GDPR silme hakkı). Randevu ve ödeme geçmişi iş kayıtları için saklanır ama kişisel bilgiler artık görünmez. Bu işlem geri alınamaz.';
  }

  @override
  String get customersAnonymizeConfirm => 'Verileri Sil';

  @override
  String get dataPrivacyConsent => 'Veri Gizliliği';

  @override
  String get consentRegionTR =>
      '6698 sayılı KVKK kapsamında kişisel verilerimin bu stüdyo tarafından işlenmesini onaylıyorum.';

  @override
  String get consentRegionEU =>
      'Kişisel verilerimin bu stüdyo tarafından GDPR\'a uygun şekilde işlenmesini onaylıyorum.';

  @override
  String get consentRegionUS =>
      'Bu stüdyonun kişisel sağlık verilerimi işleme uygulamalarını kabul ediyorum.';

  @override
  String get navStaff => 'Personel';

  @override
  String get staffInviteArtist => 'Sanatçı Davet Et';

  @override
  String get staffArtistName => 'İsim';

  @override
  String get staffArtistEmail => 'Email';

  @override
  String get staffInviteSent => 'Davet gönderildi.';

  @override
  String get staffInviteFailed => 'Davet gönderilemedi.';

  @override
  String get staffInviteEmailNotSent =>
      'Davet kaydedildi ama email iletilemedi. Davetlilere email gidebilmesi için Resend\'de kendi domain\'inizi doğrulayın, ya da kayıt talimatını kendiniz iletin.';

  @override
  String get staffRoleOwner => 'Sahip';

  @override
  String get staffRoleArtist => 'Sanatçı';

  @override
  String get staffStatusInvited => 'Bekliyor';

  @override
  String get staffChangeRole => 'Rol Değiştir';

  @override
  String get staffCommission => 'Komisyon';

  @override
  String get staffSetCommission => 'Komisyon Belirle';

  @override
  String get staffCommissionRate => 'Komisyon oranı (%)';

  @override
  String get staffCommissionUpdated => 'Komisyon oranı güncellendi.';

  @override
  String get validationCommissionInvalid =>
      '0 ile 100 arasında bir değer girin';

  @override
  String get staffRemoveArtist => 'Kaldır';

  @override
  String get staffRemoveConfirmTitle => 'Personeli Kaldır';

  @override
  String staffRemoveConfirmMessage(String name) {
    return '$name bu stüdyodan kaldırılacak. Bu işlem geri alınamaz.';
  }

  @override
  String get staffWorkingHours => 'Çalışma Saatleri';

  @override
  String get staffEditWorkingHours => 'Çalışma Saatlerini Düzenle';

  @override
  String get staffDayMon => 'Pzt';

  @override
  String get staffDayTue => 'Sal';

  @override
  String get staffDayWed => 'Çar';

  @override
  String get staffDayThu => 'Per';

  @override
  String get staffDayFri => 'Cum';

  @override
  String get staffDaySat => 'Cmt';

  @override
  String get staffDaySun => 'Paz';

  @override
  String get staffEmptyState => 'Henüz personel yok.';

  @override
  String get selectArtist => 'Atanan Sanatçı (isteğe bağlı)';

  @override
  String get filterAllArtists => 'Tümü';

  @override
  String get validationArtistNameRequired => 'İsim gerekli';

  @override
  String get validationArtistEmailRequired => 'Email gerekli';

  @override
  String get financeTabOverview => 'Özet';

  @override
  String get financeTabPayments => 'Ödemeler';

  @override
  String get financeTabExpenses => 'Giderler';

  @override
  String get expensesTotalThisMonth => 'Bu ayki gider';

  @override
  String get expensesEmpty => 'Henüz gider kaydı yok.';

  @override
  String get addExpense => 'Gider Ekle';

  @override
  String get expenseAmount => 'Tutar';

  @override
  String get expenseDescriptionOptional => 'Açıklama (isteğe bağlı)';

  @override
  String get expenseCategory => 'Kategori';

  @override
  String get expenseDate => 'Tarih';

  @override
  String get expenseAdded => 'Gider eklendi.';

  @override
  String get expenseDeleted => 'Gider silindi.';

  @override
  String get deleteExpenseTitle => 'Gideri Sil';

  @override
  String get deleteExpenseConfirm => 'Bu gider kalıcı olarak silinecek.';

  @override
  String get delete => 'Sil';

  @override
  String get validationAmountRequired => 'Tutar gerekli';

  @override
  String get validationAmountInvalid => 'Geçerli bir tutar girin';

  @override
  String get expenseCategoryRent => 'Kira';

  @override
  String get expenseCategorySupplies => 'Malzeme';

  @override
  String get expenseCategoryEquipment => 'Ekipman';

  @override
  String get expenseCategorySalary => 'Maaş';

  @override
  String get expenseCategoryUtilities => 'Fatura';

  @override
  String get expenseCategoryMarketing => 'Pazarlama';

  @override
  String get expenseCategoryOther => 'Diğer';

  @override
  String get appointmentPriceOptional => 'Anlaşılan tutar (isteğe bağlı)';

  @override
  String get balanceDue => 'Kalan borç';

  @override
  String get balanceTotalAgreed => 'Anlaşılan toplam';

  @override
  String get balanceTotalPaid => 'Ödenen toplam';

  @override
  String get balanceSettled => 'Bekleyen borç yok';

  @override
  String get settingsServices => 'Hizmetler ve Fiyatlar';

  @override
  String get settingsServicesSubtitle =>
      'Yeni randevularda kullanılan fiyat listesi';

  @override
  String get servicesEmpty =>
      'Henüz hizmet yok. Yaptığınız işleri ekleyin, yeni randevularda fiyat kendiliğinden dolsun.';

  @override
  String get serviceAdd => 'Hizmet Ekle';

  @override
  String get serviceEdit => 'Hizmeti Düzenle';

  @override
  String get serviceName => 'Hizmet adı';

  @override
  String get serviceNameRequired => 'Hizmet adı gerekli';

  @override
  String get servicePriceOptional => 'Varsayılan fiyat (isteğe bağlı)';

  @override
  String get servicePriceVaries => 'Fiyat değişken';

  @override
  String get serviceDurationOptional => 'Süre, dakika (isteğe bağlı)';

  @override
  String serviceDurationMinutes(int minutes) {
    return '$minutes dk';
  }

  @override
  String get serviceActivate => 'Aktifleştir';

  @override
  String get serviceDeactivate => 'Pasifleştir';

  @override
  String get serviceDeleteTitle => 'Hizmeti Sil';

  @override
  String get serviceDeleteConfirm =>
      'Hizmet seçiciden kaldırılacak. Geçmiş randevular kayıtlı fiyatlarını korur.';

  @override
  String get appointmentService => 'Hizmet (isteğe bağlı)';

  @override
  String get appointmentServiceNone => 'Hizmet yok';

  @override
  String get appointmentServiceLabel => 'Hizmet';

  @override
  String get financeNoPayments => 'Henüz ödeme yok.';

  @override
  String get reportsPeriodThisMonth => 'Bu Ay';

  @override
  String get reportsPeriodLastMonth => 'Geçen Ay';

  @override
  String get reportsPeriodLast6Months => 'Son 6 Ay';

  @override
  String get reportsRevenueTrend => 'Ciro Trendi';

  @override
  String get reportsPeriodRevenue => 'Ciro';

  @override
  String get reportsOccupancy => 'Doluluk';

  @override
  String reportsBusyDays(int busy, int open) {
    return '$open açık günün $busy tanesi dolu';
  }

  @override
  String get reportsNoShowRate => 'Gelmeme Oranı';

  @override
  String get reportsAppointmentsPerDay => 'Günlük Randevu';

  @override
  String get reportsTopInks => 'En Çok Kullanılan Boyalar';

  @override
  String reportsUsageCount(int count) {
    return '$count kullanım';
  }

  @override
  String get reportsNoData => 'Bu dönem için veri yok';

  @override
  String get navMore => 'Diğer';

  @override
  String get appointmentPhoto => 'Dövme Fotoğrafı';

  @override
  String get photoOptional => 'İsteğe bağlı';

  @override
  String get addPhoto => 'Fotoğraf Ekle';

  @override
  String get changePhoto => 'Fotoğraf Ekle/Değiştir';

  @override
  String get takePhoto => 'Fotoğraf Çek';

  @override
  String get chooseFromGallery => 'Galeriden Seç';

  @override
  String get removePhoto => 'Fotoğrafı Kaldır';

  @override
  String get photoUploadFailed =>
      'Fotoğraf yüklenemedi — randevu fotoğrafsız kaydedildi.';

  @override
  String get photoUpdated => 'Fotoğraf güncellendi.';

  @override
  String get requestDetail => 'Talep Detayı';

  @override
  String get appointmentDetail => 'Randevu Detayı';

  @override
  String get dashboardTodayAppointments => 'Bugünkü Randevular';

  @override
  String get dashboardMonthRevenue => 'Bu Ayın Cirosu';

  @override
  String get dashboardPendingRequests => 'Bekleyen Talepler';

  @override
  String get customerDetail => 'Müşteri Detayı';

  @override
  String get customerNotes => 'Notlar';

  @override
  String get customerNewBadge => 'YENİ';

  @override
  String get customersSort => 'Sırala';

  @override
  String get sortAZ => 'İsim A → Z';

  @override
  String get sortZA => 'İsim Z → A';

  @override
  String get sortNewestFirst => 'Önce en yeni';

  @override
  String get sortOldestFirst => 'Önce en eski';

  @override
  String get paymentStatusPaid => 'Ödendi';

  @override
  String get paymentStatusUnpaid => 'Ödenmedi';

  @override
  String get paymentStatusPartial => 'Kısmi ödendi';

  @override
  String get inkExpiredBadge => 'SKT GEÇMİŞ';

  @override
  String get inkExpiredWarning =>
      'Uyarı: bu mürekkebin son kullanma tarihi geçmiş (REACH). Kullanmak istediğinizden emin olun.';

  @override
  String get noInksInInventory => 'Envanterde ürün bulunamadı.';

  @override
  String get searchInventory => 'Envanterde ara...';

  @override
  String get searchStaff => 'Personelde ara...';

  @override
  String get formTemplateIntake => 'Sağlık ve Kabul Formu';

  @override
  String get formTemplateGuardian => 'Veli/Vasi Onam Formu';

  @override
  String get formTemplatePhotoRelease => 'Fotoğraf İzin Formu';

  @override
  String get formTemplateAftercare => 'Bakım Talimatları Onayı';

  @override
  String get formsSheetTitle => 'Onam Formları';

  @override
  String get formStatusFilled => 'Dolduruldu';

  @override
  String get formStatusNotFilled => 'Doldurulmadı';

  @override
  String formsChipLabel(int filled, int total) {
    return 'Formlar $filled/$total';
  }

  @override
  String get formGuardianName => 'Veli/vasi adı soyadı';

  @override
  String get formGuardianRelationship => 'Müşteriye yakınlık derecesi';

  @override
  String get formGuardianStatementLegal => 'Müşterinin yasal velisi/vasisiyim.';

  @override
  String get formGuardianStatementConsent =>
      'Velayetim altındaki reşit olmayan kişiye bu işlemin uygulanmasına onay veriyorum.';

  @override
  String get formPhotoStatementProcedure =>
      'Dövmemin/işlemimin fotoğraflarının çekilmesine izin veriyorum.';

  @override
  String get formPhotoStatementSocial =>
      'Bu fotoğrafların stüdyonun sosyal medyasında ve portfolyosunda kullanılmasına izin veriyorum.';

  @override
  String get formPhotoStatementFace =>
      'Paylaşılan fotoğraflarda yüzümün görünmesine izin veriyorum.';

  @override
  String get formFieldOptional => 'İsteğe bağlı';

  @override
  String get formAftercareStatementReceived =>
      'Bakım talimatlarını aldım ve anladım.';

  @override
  String get formAftercareStatementRisks =>
      'Talimatlara uyulmadığında oluşabilecek iyileşme risklerini anlıyorum.';

  @override
  String get formValidationAllRequired =>
      'Lütfen tüm zorunlu alanları doldurun.';

  @override
  String get inkExpiringBadge => 'SKT YAKIN';

  @override
  String get financeTabPayouts => 'Hakediş';

  @override
  String get payoutsOutstanding => 'Bekleyen hakediş';

  @override
  String get payoutsCollected => 'Tahsilat';

  @override
  String get payoutsEarned => 'Hakediş';

  @override
  String get payoutsPaid => 'Ödenen';

  @override
  String get payoutsBalance => 'Bekleyen';

  @override
  String get payoutsPay => 'Ödeme yap';

  @override
  String get payoutsRecordTitle => 'Hakediş ödemesi';

  @override
  String get payoutsNote => 'Not (isteğe bağlı)';

  @override
  String get payoutsHistory => 'Hakediş ödemeleri';

  @override
  String get payoutsHistoryEmpty => 'Henüz ödeme yapılmadı.';

  @override
  String get payoutsEmpty =>
      'Hakedişi olan sanatçı yok. Komisyon oranları Personel ekranından girilir.';

  @override
  String get payoutsDeleteConfirm => 'Bu ödeme silinsin mi?';

  @override
  String get payoutsFootnote =>
      'Hakediş, tahsil edilen ödemelerden ödeme anındaki komisyon oranıyla hesaplanır. Bekleyen tutar tüm zamanları kapsar.';

  @override
  String get payoutsPreviousMonth => 'Önceki ay';

  @override
  String get payoutsNextMonth => 'Sonraki ay';

  @override
  String get appointmentDuration => 'Süre';

  @override
  String get appointmentDurationNone => 'Belirtilmedi';

  @override
  String durationMinutesShort(int minutes) {
    return '$minutes dk';
  }

  @override
  String durationHoursShort(int hours) {
    return '$hours sa';
  }

  @override
  String durationHoursMinutesShort(int hours, int minutes) {
    return '$hours sa $minutes dk';
  }

  @override
  String get appointmentConflictTitle => 'Saat çakışıyor';

  @override
  String get appointmentConflictBody =>
      'Bu sanatçının aynı saatte başka randevusu var:';

  @override
  String get appointmentConflictSaveAnyway => 'Yine de kaydet';

  @override
  String get appointmentChangeDuration => 'Süreyi değiştir';

  @override
  String get reportsNet => 'Net (ciro − gider − hakediş)';

  @override
  String reportsNetBreakdown(String expenses, String payouts) {
    return 'Gider $expenses · Hakediş ödemesi $payouts';
  }

  @override
  String get dayClosingTitle => 'Gün sonu';

  @override
  String get dayClosingOpenToday => 'Bugün henüz kapatılmadı';

  @override
  String dayClosingClosedToday(String difference) {
    return 'Bugün kapatıldı · fark $difference';
  }

  @override
  String get dayClosingClose => 'Günü kapat';

  @override
  String get dayClosingHistory => 'Kapanış geçmişi';

  @override
  String get dayClosingHistoryEmpty => 'Henüz kapanış yok.';

  @override
  String dayClosingSystem(String amount) {
    return 'Kayıtlı: $amount';
  }

  @override
  String get dayClosingCounted => 'Sayılan';

  @override
  String get dayClosingCountedHint => 'Saymadıysanız boş bırakın';

  @override
  String get dayClosingMatch => 'Tutuyor';

  @override
  String get dayClosingTotalDifference => 'Toplam fark';

  @override
  String get dayClosingNote => 'Not (isteğe bağlı)';

  @override
  String dayClosingAlreadyClosed(String time) {
    return 'Bu gün $time saatinde kapatıldı.';
  }

  @override
  String get dayClosingDelete => 'Kapanışı sil';

  @override
  String get dayClosingDeleteConfirm =>
      'Bu kapanış silinsin mi? Günü sonra yeniden kapatabilirsiniz.';

  @override
  String get appointmentEdit => 'Randevuyu düzenle';

  @override
  String get appointmentUpdated => 'Randevu güncellendi';

  @override
  String get appointmentDate => 'Tarih';

  @override
  String get inventoryCategoryInk => 'Mürekkep';

  @override
  String get inventoryCategorySupply => 'Sarf malzeme';

  @override
  String get inventoryFilterAll => 'Tümü';

  @override
  String inventoryFilterLow(int count) {
    return 'Azalan ($count)';
  }

  @override
  String get inventoryQuantity => 'Adet';

  @override
  String get inventoryMinQuantity => 'Uyarı adedi';

  @override
  String get inventoryStock => 'Stok';

  @override
  String get inventoryStockLow => 'Azaldı';

  @override
  String get inventoryStockOut => 'Tükendi';

  @override
  String get inventoryStockHint => 'Boş bırakılırsa adet takip edilmez';

  @override
  String get inventoryIncrease => 'Bir artır';

  @override
  String get inventoryDecrease => 'Bir azalt';

  @override
  String get exportTitle => 'Dışa aktar';

  @override
  String get exportHint =>
      'Seçilen ayın dökümü CSV olarak paylaşılır; Excel ve Numbers açar.';

  @override
  String get exportPayments => 'Ödemeler';

  @override
  String get exportExpenses => 'Giderler';

  @override
  String get exportPayouts => 'Hakediş';

  @override
  String get exportColumnDate => 'Tarih';

  @override
  String get exportColumnCustomer => 'Müşteri';

  @override
  String get exportColumnDescription => 'Açıklama';

  @override
  String get exportColumnArtist => 'Sanatçı';

  @override
  String get exportColumnRate => 'Komisyon %';

  @override
  String exportFailed(String error) {
    return 'Dışa aktarılamadı: $error';
  }

  @override
  String get staffSetPay => 'Hakediş ayarı';

  @override
  String get payTypeCommission => 'Komisyon';

  @override
  String get payTypeFixed => 'Sabit';

  @override
  String get payTypeFixedPlus => 'Sabit + prim';

  @override
  String get staffMonthlySalary => 'Aylık sabit';

  @override
  String get staffBonusRate => 'Prim oranı (%)';

  @override
  String get staffPayFromThisMonth =>
      'Sabit tutar bu aydan itibaren, her ayın başında tam ay olarak hakedişe yazılır. Geçmiş aylar değişmez.';

  @override
  String payLabelCommission(String rate) {
    return '%$rate';
  }

  @override
  String payLabelFixed(String amount) {
    return 'Sabit $amount';
  }

  @override
  String payLabelFixedPlus(String amount, String rate) {
    return 'Sabit $amount + %$rate';
  }

  @override
  String payoutsSalaryIncluded(String amount) {
    return 'Hakedişe $amount sabit dahil';
  }

  @override
  String get staffPayUpdated => 'Hakediş ayarı güncellendi.';

  @override
  String get validationSalaryInvalid => 'Geçerli bir tutar girin';

  @override
  String get exportColumnSalary => 'Sabit';

  @override
  String get changeRequestSent =>
      'Tarih, süre ve ücret değişikliği sahibin onayına gönderildi.';

  @override
  String get changeRequestPendingPill => 'Onay bekliyor';

  @override
  String get changeRequestsTitle => 'Değişiklik talepleri';

  @override
  String get changeRequestApprove => 'Onayla';

  @override
  String get changeRequestReject => 'Reddet';

  @override
  String changeRequestBy(String name) {
    return '$name istiyor';
  }

  @override
  String get changeRequestWithdraw => 'Talebi geri çek';

  @override
  String get changeRequestApproved => 'Değişiklik uygulandı.';

  @override
  String get changeRequestRejected => 'Talep reddedildi.';

  @override
  String get changeRequestDate => 'Tarih/saat';

  @override
  String get changeRequestDuration => 'Süre';

  @override
  String get changeRequestPrice => 'Ücret';

  @override
  String get changeRequestNone => '—';

  @override
  String get staffRequireApproval => 'Saat ve ücret değişiklikleri onaya bağlı';

  @override
  String get staffRequireApprovalHint =>
      'Açıkken personel randevunun tarih, süre ve ücret değişikliklerini talep eder; siz onaylayınca uygulanır.';

  @override
  String get auditTitle => 'Kayıt geçmişi';

  @override
  String get auditEmpty => 'Henüz kayıt yok.';

  @override
  String get auditHint =>
      'Ödeme, gider, hakediş ödemesi ve gün sonu kayıtlarındaki her ekleme, değişiklik ve silme. Bu liste değiştirilemez.';

  @override
  String get auditPayment => 'Ödeme';

  @override
  String get auditExpense => 'Gider';

  @override
  String get auditPayout => 'Hakediş ödemesi';

  @override
  String get auditClosing => 'Gün sonu kapanışı';

  @override
  String get auditInserted => 'eklendi';

  @override
  String get auditUpdated => 'değiştirildi';

  @override
  String get auditDeleted => 'silindi';

  @override
  String get auditSystem => 'Sistem';

  @override
  String get auditUnknownUser => 'Eski personel';

  @override
  String get paymentDeleteConfirm =>
      'Bu ödeme silinsin mi? Silme işlemi kayıt geçmişinde görünür.';

  @override
  String get paymentDeleted => 'Ödeme silindi.';

  @override
  String get inventoryCategoryProduct => 'Satış ürünü';

  @override
  String get inventorySalePrice => 'Satış fiyatı';

  @override
  String get productSell => 'Ürün sat';

  @override
  String get productSaleTitle => 'Ürün satışı';

  @override
  String get productSaleProduct => 'Ürün';

  @override
  String get productSaleOther => 'Diğer (elle yaz)';

  @override
  String get productSaleName => 'Ürün adı';

  @override
  String get productSaleUnitPrice => 'Birim fiyat';

  @override
  String get productSaleTotal => 'Toplam';

  @override
  String get productSaleSaved => 'Satış kaydedildi.';

  @override
  String productSaleInStock(int count) {
    return 'Stokta $count';
  }

  @override
  String reportsProductSalesIncluded(String amount) {
    return '$amount ürün satışı dahil';
  }

  @override
  String get exportColumnProduct => 'Ürün';

  @override
  String get calendarTimelineView => 'Saat çizelgesi';

  @override
  String get calendarListView => 'Liste';

  @override
  String get procedureLabel => 'İşlem';

  @override
  String get procedureTattoo => 'Dövme';

  @override
  String get procedurePiercing => 'Piercing';

  @override
  String get procedureRemoval => 'Dövme silme';

  @override
  String get piercingPlacement => 'Bölge';

  @override
  String get piercingJewelry => 'Takı';

  @override
  String get removalSession => 'Seans';

  @override
  String get removalTotalSessions => 'Toplam seans';

  @override
  String get removalLaser => 'Lazer ayarı';

  @override
  String removalSessionOfTotal(String session, String total) {
    return '$session/$total. seans';
  }

  @override
  String removalSessionNth(String session) {
    return '$session. seans';
  }

  @override
  String get formTemplatePiercing => 'Piercing Onamı';

  @override
  String get formTemplateRemoval => 'Lazer Silme Onamı';

  @override
  String get formPiercingStatementAllergy =>
      'Takı malzemelerine (nikel vb.) bilinen bir alerjim yok.';

  @override
  String get formPiercingStatementHealing =>
      'İyileşmenin aylar sürebileceğini ve bakım talimatlarına uymam gerektiğini anladım.';

  @override
  String get formPiercingStatementNotPregnant =>
      'Hamile ya da emziren değilim.';

  @override
  String get formRemovalStatementSessions =>
      'Tam silme için birden fazla seans gerektiğini ve sonucun garanti edilmediğini anladım.';

  @override
  String get formRemovalStatementSun =>
      'İşlem bölgesini son 4 haftada güneşe ya da bronzlaştırıcıya maruz bırakmadım.';

  @override
  String get formRemovalStatementRisks =>
      'Kabarma, kabuklanma, renk değişikliği ve iz kalabileceğini anladım.';

  @override
  String get locationsTitle => 'Şubeler';

  @override
  String get locationsSubtitle => 'Birden fazla şubeniz varsa ekleyin';

  @override
  String get locationsEmpty =>
      'Henüz şube yok. Tek şubeli stüdyoda gerekmez; ikinci şubeyi eklediğinizde randevu ve kasa şubeye göre ayrılır.';

  @override
  String get locationAdd => 'Şube ekle';

  @override
  String get locationEdit => 'Şubeyi düzenle';

  @override
  String get locationName => 'Şube adı';

  @override
  String get locationAddress => 'Adres (isteğe bağlı)';

  @override
  String get locationNameRequired => 'Şube adı gerekli';

  @override
  String get locationDeactivate => 'Pasife al';

  @override
  String get locationActivate => 'Etkinleştir';

  @override
  String get locationInactive => 'Pasif';

  @override
  String get locationLabel => 'Şube';

  @override
  String get locationAll => 'Tüm şubeler';

  @override
  String get locationNone => 'Belirtilmedi';

  @override
  String get expenseLocationShared => 'Ortak (tüm şubeler)';

  @override
  String get expensesSharedExcluded => 'Ortak giderler hariç';

  @override
  String reportsNetBranchBreakdown(Object expenses) {
    return 'Şube giderleri $expenses · ortak giderler ve hakediş hariç';
  }

  @override
  String dayClosingBranchesClosed(int closed, int total) {
    return 'Bugün $closed/$total şube kapandı';
  }

  @override
  String dayClosingUnassigned(Object amount) {
    return 'Bugünkü $amount tahsilatın şubesi yok; hiçbir şubenin sayımına girmez.';
  }

  @override
  String get staffHomeLocation => 'Ana şube';

  @override
  String payoutsAtLocation(Object collected, Object earned) {
    return 'Bu şubede: tahsilat $collected · pay $earned';
  }

  @override
  String get expenseLocationSharedShort => 'Ortak';

  @override
  String get serviceSupplies => 'Sarf malzemeleri';

  @override
  String get serviceSuppliesHint =>
      'Bu hizmetle bir randevu tamamlanınca bu adetler stoktan düşer.';

  @override
  String get serviceSupplyAdd => 'Malzeme ekle';

  @override
  String get serviceSuppliesNone =>
      'Envanterde adedi takip edilen sarf malzemesi henüz yok.';

  @override
  String serviceSuppliesCount(int count) {
    return '$count sarf malzemesi';
  }
}
