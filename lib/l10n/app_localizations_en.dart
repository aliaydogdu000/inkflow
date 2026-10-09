// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'InkFlow';

  @override
  String get appSubtitle => 'Tattoo Studio Management';

  @override
  String get signIn => 'Sign In';

  @override
  String get signUp => 'Sign Up';

  @override
  String get signOut => 'Sign Out';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get confirmPassword => 'Confirm Password';

  @override
  String get noAccountPrompt => 'Don\'t have an account? ';

  @override
  String get hasAccountPrompt => 'Already have an account? ';

  @override
  String get createYourAccount => 'Create your account';

  @override
  String get validationEmailRequired => 'Email address is required';

  @override
  String get validationEmailInvalid => 'Enter a valid email address';

  @override
  String get validationPasswordRequired => 'Password is required';

  @override
  String get validationPasswordTooShort =>
      'Password must be at least 6 characters';

  @override
  String get validationConfirmPasswordRequired =>
      'Password confirmation is required';

  @override
  String get validationPasswordsDoNotMatch => 'Passwords do not match';

  @override
  String get errorSignInFailed => 'Sign in failed. Please try again.';

  @override
  String get errorSignUpFailed => 'Sign up failed. Please try again.';

  @override
  String get errorSignOutFailed => 'Could not sign out. Please try again.';

  @override
  String get errorInvalidCredentials => 'Invalid email or password.';

  @override
  String get errorEmailNotConfirmed =>
      'Your email has not been verified. Please check your inbox.';

  @override
  String get errorUserAlreadyRegistered => 'This email is already registered.';

  @override
  String get errorPasswordTooShort =>
      'Password is too short. Must be at least 6 characters.';

  @override
  String get errorUnexpected => 'An unexpected error occurred.';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get resetPasswordTitle => 'Reset Password';

  @override
  String get resetPasswordEmailPrompt =>
      'Enter your email address and we will send you a verification code.';

  @override
  String get resetPasswordSendCode => 'Send Code';

  @override
  String resetPasswordCodePrompt(String email) {
    return 'We sent a verification code to $email. Enter it below along with your new password.';
  }

  @override
  String get resetPasswordCode => 'Verification code';

  @override
  String get resetPasswordNewPassword => 'New password';

  @override
  String get resetPasswordSubmit => 'Update Password';

  @override
  String get resetPasswordBackToSignIn => 'Back to sign in';

  @override
  String get validationCodeRequired => 'Verification code is required';

  @override
  String get validationCodeInvalid =>
      'Enter the code exactly as it appears in the email';

  @override
  String get errorResetRequestFailed =>
      'The code could not be sent. Please try again.';

  @override
  String get errorResetCodeInvalid => 'The code is invalid or has expired.';

  @override
  String get errorResetFailed =>
      'Your password could not be updated. Please try again.';

  @override
  String get errorSamePassword =>
      'That is already your current password, so nothing was changed. You are signed in.';

  @override
  String get notificationChannelName => 'Booking requests';

  @override
  String get notificationChannelDescription =>
      'Alerts about new booking requests for your studio.';

  @override
  String get homeTitle => 'Home';

  @override
  String get homeWelcome => 'Welcome';

  @override
  String get navCalendar => 'Calendar';

  @override
  String get navCustomers => 'Customers';

  @override
  String get navInbox => 'Inbox';

  @override
  String get navInventory => 'Inventory';

  @override
  String get navFinance => 'Finance';

  @override
  String get navSettings => 'Settings';

  @override
  String get settingsLogout => 'Logout';

  @override
  String get searchCustomers => 'Search customers...';

  @override
  String get addCustomer => 'Add Customer';

  @override
  String get name => 'Name';

  @override
  String get phone => 'Phone';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get noCustomersFound => 'No customers found.';

  @override
  String get validationNameRequired => 'Name is required';

  @override
  String get customerAdded => 'Customer added successfully.';

  @override
  String get customerUpdated => 'Customer updated successfully.';

  @override
  String get customerDeleted => 'Customer deleted.';

  @override
  String get appointments => 'Appointments';

  @override
  String get addAppointment => 'Add Appointment';

  @override
  String get selectTime => 'Select Time';

  @override
  String get status => 'Status';

  @override
  String get notes => 'Notes';

  @override
  String get selectCustomer => 'Select Customer';

  @override
  String get statusPending => 'Pending';

  @override
  String get statusConfirmed => 'Confirmed';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String get statusCompleted => 'Completed';

  @override
  String get statusNoShow => 'No-show';

  @override
  String get noAppointmentsToday => 'No appointments scheduled for this day.';

  @override
  String get validationCustomerRequired => 'Please select a customer';

  @override
  String get validationTimeRequired => 'Please select a time';

  @override
  String get appointmentAdded => 'Appointment scheduled successfully.';

  @override
  String get appointmentStatusUpdated => 'Appointment status updated.';

  @override
  String get appointmentDeleted => 'Appointment cancelled.';

  @override
  String get appointmentDeleteOrCancel => 'Delete / Cancel';

  @override
  String get questionAdult => 'I am over 18 years old.';

  @override
  String get questionBloodDisease =>
      'I do not have any blood-borne diseases (Hepatitis, HIV, etc.).';

  @override
  String get questionSkinDisease =>
      'I do not have diabetes, keloids, or any skin allergies.';

  @override
  String get questionSterile =>
      'I confirm that the materials used are sterile.';

  @override
  String get signature => 'Signature';

  @override
  String get clearSignature => 'Clear Signature';

  @override
  String get confirmAndSubmit => 'Confirm and Submit';

  @override
  String get consentValidationSignatureRequired =>
      'Please provide your signature.';

  @override
  String get consentFormSaved => 'Consent form saved successfully.';

  @override
  String get noNewRequests => 'No new requests.';

  @override
  String get notSpecified => 'Not specified';

  @override
  String get preferredDate => 'Preferred Date';

  @override
  String get tattooDescription => 'Tattoo Description';

  @override
  String get approve => 'Approve';

  @override
  String get decline => 'Decline';

  @override
  String get inventory => 'Inventory';

  @override
  String get addInk => 'Add Item';

  @override
  String get brand => 'Brand';

  @override
  String get itemName => 'Item Name';

  @override
  String get lotNumber => 'Lot Number';

  @override
  String get expirationDate => 'Expiration Date';

  @override
  String get hexColor => 'Hex Color';

  @override
  String get finance => 'Finance';

  @override
  String get monthlyRevenue => 'Monthly Revenue';

  @override
  String get paymentHistory => 'Payment History';

  @override
  String get takePayment => 'Take Payment';

  @override
  String get selectUsedInks => 'Select Used Inks';

  @override
  String get amount => 'Amount';

  @override
  String get paymentType => 'Payment Type';

  @override
  String get paymentMethod => 'Payment Method';

  @override
  String get fullPayment => 'Full Payment';

  @override
  String get deposit => 'Deposit';

  @override
  String get cash => 'Cash';

  @override
  String get creditCard => 'Credit Card';

  @override
  String get bankTransfer => 'Bank transfer';

  @override
  String get paymentAddMethod => 'Add another method';

  @override
  String get paymentRemoveMethod => 'Remove this method';

  @override
  String get paymentSplitTotal => 'Total';

  @override
  String get paymentByMethod => 'By method';

  @override
  String get retry => 'Retry';

  @override
  String get validationExpirationDateRequired =>
      'Please select an expiration date';

  @override
  String get subscriptionCheckFailed =>
      'Could not verify your subscription. Please check your connection and try again.';

  @override
  String get paywallTitle => 'InkFlow Pro';

  @override
  String get paywallHeadline => 'Unlock your studio\'s full potential';

  @override
  String get paywallFeatureAppointments => 'Unlimited appointments & customers';

  @override
  String get paywallFeatureConsent => 'Digital consent forms with e-signature';

  @override
  String get paywallFeatureInventory => 'Ink inventory, lot & expiry tracking';

  @override
  String get paywallFeatureFinance => 'Payments & finance overview';

  @override
  String get paywallMonthly => 'Monthly';

  @override
  String get paywallYearly => 'Yearly';

  @override
  String get paywallBestValue => 'Best value';

  @override
  String get paywallPriceAtCheckout => 'Price shown at checkout';

  @override
  String get paywallSubscribe => 'Subscribe';

  @override
  String get paywallRestore => 'Restore Purchases';

  @override
  String get paywallTerms => 'Terms of Use';

  @override
  String get paywallPrivacy => 'Privacy Policy';

  @override
  String get paywallErrorStoreNotConfigured =>
      'The store is not available in this build.';

  @override
  String get paywallErrorPurchaseFailed => 'Purchase failed. Please try again.';

  @override
  String get paywallErrorRestoreFailed => 'Restore failed. Please try again.';

  @override
  String get paywallErrorNothingToRestore =>
      'No active subscription found to restore.';

  @override
  String get settingsAccount => 'Account';

  @override
  String get settingsStudio => 'Studio';

  @override
  String get settingsStudioName => 'Studio Name';

  @override
  String get settingsStudioLoadFailed => 'Could not load studio info';

  @override
  String get settingsStudioUpdateFailed =>
      'Could not update studio info. Please try again.';

  @override
  String get settingsSubscription => 'Subscription';

  @override
  String get settingsSubscriptionStatus => 'Status';

  @override
  String get settingsSubscriptionActive => 'Active';

  @override
  String get settingsSubscriptionExpired => 'Expired';

  @override
  String settingsSubscriptionTrial(int days) {
    return 'Trial — $days days left';
  }

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageAutomatic => 'Automatic (device language)';

  @override
  String get languageTurkish => 'Türkçe';

  @override
  String get languageEnglish => 'English';

  @override
  String get settingsCurrency => 'Currency';

  @override
  String get currencyTRY => 'Turkish Lira';

  @override
  String get currencyUSD => 'US Dollar';

  @override
  String get currencyEUR => 'Euro';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get themeSystem => 'Automatic (device setting)';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get settingsBookingLink => 'Public Booking Link';

  @override
  String get bookingLinkExplain =>
      'Share this link so customers can request an appointment themselves. It works well in your Instagram bio; the QR code is handy in the studio or on a card.';

  @override
  String get bookingChannelPrompt => 'Where will you share it?';

  @override
  String get bookingChannelGeneral => 'General';

  @override
  String get bookingChannelInstagram => 'Instagram';

  @override
  String get bookingChannelWhatsapp => 'WhatsApp';

  @override
  String get bookingChannelQr => 'QR code';

  @override
  String inboxSourceLabel(String source) {
    return 'via $source';
  }

  @override
  String get bookingLinkCopyForBio => 'Copy link';

  @override
  String get bookingLinkShare => 'Share';

  @override
  String bookingLinkShareText(String studio, String url) {
    return 'Book an appointment at $studio: $url';
  }

  @override
  String get settingsBookingLinkCopied => 'Booking link copied to clipboard';

  @override
  String get customersAnonymizeDialogTitle => 'Erase Personal Data';

  @override
  String customersAnonymizeDialogBody(String name) {
    return 'This will permanently remove $name\'s name, email, and phone number (GDPR / KVKK right to erasure). Their appointment and payment history is kept for business records, but will no longer show personal details. This cannot be undone.';
  }

  @override
  String get customersAnonymizeConfirm => 'Erase Data';

  @override
  String get dataPrivacyConsent => 'Data Privacy';

  @override
  String get consentRegionTR =>
      '6698 sayılı KVKK kapsamında kişisel verilerimin bu stüdyo tarafından işlenmesini onaylıyorum.';

  @override
  String get consentRegionEU =>
      'I consent to the processing of my personal data by this studio in accordance with the GDPR.';

  @override
  String get consentRegionUS =>
      'I acknowledge this studio\'s health information handling practices for my personal data.';

  @override
  String get navStaff => 'Staff';

  @override
  String get staffInviteArtist => 'Invite Artist';

  @override
  String get staffArtistName => 'Name';

  @override
  String get staffArtistEmail => 'Email';

  @override
  String get staffInviteSent => 'Invite sent.';

  @override
  String get staffInviteFailed => 'Could not send invite.';

  @override
  String get staffInviteEmailNotSent =>
      'Invite saved, but the email could not be delivered. Verify a custom domain in Resend to email invitees, or share the sign-up instructions manually.';

  @override
  String get staffRoleOwner => 'Owner';

  @override
  String get staffRoleArtist => 'Artist';

  @override
  String get staffStatusInvited => 'Pending';

  @override
  String get staffChangeRole => 'Change Role';

  @override
  String get staffCommission => 'Commission';

  @override
  String get staffSetCommission => 'Set Commission';

  @override
  String get staffCommissionRate => 'Commission rate (%)';

  @override
  String get staffCommissionUpdated => 'Commission rate updated.';

  @override
  String get validationCommissionInvalid => 'Enter a value between 0 and 100';

  @override
  String get staffRemoveArtist => 'Remove';

  @override
  String get staffRemoveConfirmTitle => 'Remove Staff Member';

  @override
  String staffRemoveConfirmMessage(String name) {
    return '$name will be removed from this studio. This cannot be undone.';
  }

  @override
  String get staffWorkingHours => 'Working Hours';

  @override
  String get staffEditWorkingHours => 'Edit Working Hours';

  @override
  String get staffDayMon => 'Mon';

  @override
  String get staffDayTue => 'Tue';

  @override
  String get staffDayWed => 'Wed';

  @override
  String get staffDayThu => 'Thu';

  @override
  String get staffDayFri => 'Fri';

  @override
  String get staffDaySat => 'Sat';

  @override
  String get staffDaySun => 'Sun';

  @override
  String get staffEmptyState => 'No staff yet.';

  @override
  String get selectArtist => 'Assigned Artist (optional)';

  @override
  String get filterAllArtists => 'All';

  @override
  String get validationArtistNameRequired => 'Name is required';

  @override
  String get validationArtistEmailRequired => 'Email is required';

  @override
  String get financeTabOverview => 'Overview';

  @override
  String get financeTabPayments => 'Payments';

  @override
  String get financeTabExpenses => 'Expenses';

  @override
  String get expensesTotalThisMonth => 'Expenses this month';

  @override
  String get expensesEmpty => 'No expenses recorded yet.';

  @override
  String get addExpense => 'Add Expense';

  @override
  String get expenseAmount => 'Amount';

  @override
  String get expenseDescriptionOptional => 'Description (optional)';

  @override
  String get expenseCategory => 'Category';

  @override
  String get expenseDate => 'Date';

  @override
  String get expenseAdded => 'Expense added.';

  @override
  String get expenseDeleted => 'Expense deleted.';

  @override
  String get deleteExpenseTitle => 'Delete Expense';

  @override
  String get deleteExpenseConfirm =>
      'This expense will be permanently deleted.';

  @override
  String get delete => 'Delete';

  @override
  String get validationAmountRequired => 'Amount is required';

  @override
  String get validationAmountInvalid => 'Enter a valid amount';

  @override
  String get expenseCategoryRent => 'Rent';

  @override
  String get expenseCategorySupplies => 'Supplies';

  @override
  String get expenseCategoryEquipment => 'Equipment';

  @override
  String get expenseCategorySalary => 'Salary';

  @override
  String get expenseCategoryUtilities => 'Utilities';

  @override
  String get expenseCategoryMarketing => 'Marketing';

  @override
  String get expenseCategoryOther => 'Other';

  @override
  String get appointmentPriceOptional => 'Agreed price (optional)';

  @override
  String get balanceDue => 'Balance due';

  @override
  String get balanceTotalAgreed => 'Total agreed';

  @override
  String get balanceTotalPaid => 'Total paid';

  @override
  String get balanceSettled => 'No outstanding balance';

  @override
  String get settingsServices => 'Services & Prices';

  @override
  String get settingsServicesSubtitle => 'Price list used on new appointments';

  @override
  String get servicesEmpty =>
      'No services yet. Add the work you offer so prices fill in automatically on new appointments.';

  @override
  String get serviceAdd => 'Add Service';

  @override
  String get serviceEdit => 'Edit Service';

  @override
  String get serviceName => 'Service name';

  @override
  String get serviceNameRequired => 'Service name is required';

  @override
  String get servicePriceOptional => 'Default price (optional)';

  @override
  String get servicePriceVaries => 'Price varies';

  @override
  String get serviceDurationOptional => 'Duration in minutes (optional)';

  @override
  String serviceDurationMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get serviceActivate => 'Activate';

  @override
  String get serviceDeactivate => 'Deactivate';

  @override
  String get serviceDeleteTitle => 'Delete Service';

  @override
  String get serviceDeleteConfirm =>
      'The service will be removed from the picker. Past appointments keep their recorded price.';

  @override
  String get appointmentService => 'Service (optional)';

  @override
  String get appointmentServiceNone => 'No service';

  @override
  String get appointmentServiceLabel => 'Service';

  @override
  String get financeNoPayments => 'No payments yet.';

  @override
  String get reportsPeriodThisMonth => 'This Month';

  @override
  String get reportsPeriodLastMonth => 'Last Month';

  @override
  String get reportsPeriodLast6Months => 'Last 6 Months';

  @override
  String get reportsRevenueTrend => 'Revenue Trend';

  @override
  String get reportsPeriodRevenue => 'Revenue';

  @override
  String get reportsOccupancy => 'Occupancy';

  @override
  String reportsBusyDays(int busy, int open) {
    return '$busy of $open open days booked';
  }

  @override
  String get reportsNoShowRate => 'No-show Rate';

  @override
  String get reportsAppointmentsPerDay => 'Appointments per Day';

  @override
  String get reportsTopInks => 'Most Used Inks';

  @override
  String reportsUsageCount(int count) {
    return '$count uses';
  }

  @override
  String get reportsNoData => 'No data for this period';

  @override
  String get navMore => 'More';

  @override
  String get appointmentPhoto => 'Tattoo Photo';

  @override
  String get photoOptional => 'Optional';

  @override
  String get addPhoto => 'Add Photo';

  @override
  String get changePhoto => 'Add/Change Photo';

  @override
  String get takePhoto => 'Take Photo';

  @override
  String get chooseFromGallery => 'Choose from Gallery';

  @override
  String get removePhoto => 'Remove Photo';

  @override
  String get photoUploadFailed =>
      'The photo could not be uploaded — the appointment was saved without it.';

  @override
  String get photoUpdated => 'Photo updated.';

  @override
  String get requestDetail => 'Request Details';

  @override
  String get appointmentDetail => 'Appointment Details';

  @override
  String get dashboardTodayAppointments => 'Today\'s Appointments';

  @override
  String get dashboardMonthRevenue => 'This Month\'s Revenue';

  @override
  String get dashboardPendingRequests => 'Pending Requests';

  @override
  String get customerDetail => 'Customer Details';

  @override
  String get customerNotes => 'Notes';

  @override
  String get customerNewBadge => 'NEW';

  @override
  String get customersSort => 'Sort';

  @override
  String get sortAZ => 'Name A → Z';

  @override
  String get sortZA => 'Name Z → A';

  @override
  String get sortNewestFirst => 'Newest first';

  @override
  String get sortOldestFirst => 'Oldest first';

  @override
  String get paymentStatusPaid => 'Paid';

  @override
  String get paymentStatusUnpaid => 'Unpaid';

  @override
  String get paymentStatusPartial => 'Partially paid';

  @override
  String get inkExpiredBadge => 'EXPIRED';

  @override
  String get inkExpiredWarning =>
      'Warning: this ink\'s expiration date has passed (REACH). Make sure you really want to use it.';

  @override
  String get noInksInInventory => 'No items found in inventory.';

  @override
  String get searchInventory => 'Search inventory...';

  @override
  String get searchStaff => 'Search staff...';

  @override
  String get formTemplateIntake => 'Health & Intake Form';

  @override
  String get formTemplateGuardian => 'Guardian Consent';

  @override
  String get formTemplatePhotoRelease => 'Photo Release';

  @override
  String get formTemplateAftercare => 'Aftercare Acknowledgment';

  @override
  String get formsSheetTitle => 'Consent Forms';

  @override
  String get formStatusFilled => 'Filled';

  @override
  String get formStatusNotFilled => 'Not filled';

  @override
  String formsChipLabel(int filled, int total) {
    return 'Forms $filled/$total';
  }

  @override
  String get formGuardianName => 'Guardian full name';

  @override
  String get formGuardianRelationship => 'Relationship to client';

  @override
  String get formGuardianStatementLegal =>
      'I am the legal guardian of the client.';

  @override
  String get formGuardianStatementConsent =>
      'I consent to this procedure being performed on the minor in my care.';

  @override
  String get formPhotoStatementProcedure =>
      'I allow photos of my tattoo/procedure to be taken.';

  @override
  String get formPhotoStatementSocial =>
      'I allow these photos to be used on the studio\'s social media and portfolio.';

  @override
  String get formPhotoStatementFace =>
      'I allow my face to be visible in shared photos.';

  @override
  String get formFieldOptional => 'Optional';

  @override
  String get formAftercareStatementReceived =>
      'I have received and understood the aftercare instructions.';

  @override
  String get formAftercareStatementRisks =>
      'I understand the healing risks if aftercare instructions are not followed.';

  @override
  String get formValidationAllRequired =>
      'Please complete all required fields.';

  @override
  String get inkExpiringBadge => 'EXPIRING';

  @override
  String get financeTabPayouts => 'Payouts';

  @override
  String get payoutsOutstanding => 'Outstanding payouts';

  @override
  String get payoutsCollected => 'Collected';

  @override
  String get payoutsEarned => 'Earned';

  @override
  String get payoutsPaid => 'Paid';

  @override
  String get payoutsBalance => 'Outstanding';

  @override
  String get payoutsPay => 'Pay';

  @override
  String get payoutsRecordTitle => 'Record payout';

  @override
  String get payoutsNote => 'Note (optional)';

  @override
  String get payoutsHistory => 'Payouts';

  @override
  String get payoutsHistoryEmpty => 'No payouts yet.';

  @override
  String get payoutsEmpty =>
      'No artist has earnings yet. Commission rates are set on the Staff screen.';

  @override
  String get payoutsDeleteConfirm => 'Delete this payout?';

  @override
  String get payoutsFootnote =>
      'Earnings are calculated from collected payments at the commission rate in effect when each was taken. Outstanding covers all time.';

  @override
  String get payoutsPreviousMonth => 'Previous month';

  @override
  String get payoutsNextMonth => 'Next month';

  @override
  String get appointmentDuration => 'Duration';

  @override
  String get appointmentDurationNone => 'Not set';

  @override
  String durationMinutesShort(int minutes) {
    return '$minutes min';
  }

  @override
  String durationHoursShort(int hours) {
    return '$hours h';
  }

  @override
  String durationHoursMinutesShort(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get appointmentConflictTitle => 'Time conflict';

  @override
  String get appointmentConflictBody =>
      'This artist already has an appointment at this time:';

  @override
  String get appointmentConflictSaveAnyway => 'Save anyway';

  @override
  String get appointmentChangeDuration => 'Change duration';

  @override
  String get reportsNet => 'Net (revenue − expenses − payouts)';

  @override
  String reportsNetBreakdown(String expenses, String payouts) {
    return 'Expenses $expenses · Payouts $payouts';
  }

  @override
  String get dayClosingTitle => 'End of day';

  @override
  String get dayClosingOpenToday => 'Today is not closed yet';

  @override
  String dayClosingClosedToday(String difference) {
    return 'Closed today · difference $difference';
  }

  @override
  String get dayClosingClose => 'Close day';

  @override
  String get dayClosingHistory => 'Closing history';

  @override
  String get dayClosingHistoryEmpty => 'No closings yet.';

  @override
  String dayClosingSystem(String amount) {
    return 'Recorded: $amount';
  }

  @override
  String get dayClosingCounted => 'Counted';

  @override
  String get dayClosingCountedHint => 'Leave blank if not counted';

  @override
  String get dayClosingMatch => 'Matches';

  @override
  String get dayClosingTotalDifference => 'Total difference';

  @override
  String get dayClosingNote => 'Note (optional)';

  @override
  String dayClosingAlreadyClosed(String time) {
    return 'This day was closed at $time.';
  }

  @override
  String get dayClosingDelete => 'Delete closing';

  @override
  String get dayClosingDeleteConfirm =>
      'Delete this closing? You can close the day again afterwards.';

  @override
  String get appointmentEdit => 'Edit appointment';

  @override
  String get appointmentUpdated => 'Appointment updated';

  @override
  String get appointmentDate => 'Date';

  @override
  String get inventoryCategoryInk => 'Ink';

  @override
  String get inventoryCategorySupply => 'Supply';

  @override
  String get inventoryFilterAll => 'All';

  @override
  String inventoryFilterLow(int count) {
    return 'Low ($count)';
  }

  @override
  String get inventoryQuantity => 'Quantity';

  @override
  String get inventoryMinQuantity => 'Warn at';

  @override
  String get inventoryStock => 'Stock';

  @override
  String get inventoryStockLow => 'Low';

  @override
  String get inventoryStockOut => 'Out';

  @override
  String get inventoryStockHint => 'Leave blank not to track the quantity';

  @override
  String get inventoryIncrease => 'Add one';

  @override
  String get inventoryDecrease => 'Remove one';

  @override
  String get exportTitle => 'Export';

  @override
  String get exportHint =>
      'The selected month is shared as CSV; Excel and Numbers open it.';

  @override
  String get exportPayments => 'Payments';

  @override
  String get exportExpenses => 'Expenses';

  @override
  String get exportPayouts => 'Payouts';

  @override
  String get exportColumnDate => 'Date';

  @override
  String get exportColumnCustomer => 'Customer';

  @override
  String get exportColumnDescription => 'Description';

  @override
  String get exportColumnArtist => 'Artist';

  @override
  String get exportColumnRate => 'Commission %';

  @override
  String exportFailed(String error) {
    return 'Export failed: $error';
  }

  @override
  String get staffSetPay => 'Pay settings';

  @override
  String get payTypeCommission => 'Commission';

  @override
  String get payTypeFixed => 'Fixed';

  @override
  String get payTypeFixedPlus => 'Fixed + bonus';

  @override
  String get staffMonthlySalary => 'Monthly fixed';

  @override
  String get staffBonusRate => 'Bonus rate (%)';

  @override
  String get staffPayFromThisMonth =>
      'The fixed amount applies from this month, added in full at the start of each month. Past months do not change.';

  @override
  String payLabelCommission(String rate) {
    return '$rate%';
  }

  @override
  String payLabelFixed(String amount) {
    return 'Fixed $amount';
  }

  @override
  String payLabelFixedPlus(String amount, String rate) {
    return 'Fixed $amount + $rate%';
  }

  @override
  String payoutsSalaryIncluded(String amount) {
    return 'Includes $amount fixed';
  }

  @override
  String get staffPayUpdated => 'Pay settings updated.';

  @override
  String get validationSalaryInvalid => 'Enter a valid amount';

  @override
  String get exportColumnSalary => 'Fixed';

  @override
  String get changeRequestSent =>
      'Date, duration and price changes were sent to the owner for approval.';

  @override
  String get changeRequestPendingPill => 'Awaiting approval';

  @override
  String get changeRequestsTitle => 'Change requests';

  @override
  String get changeRequestApprove => 'Approve';

  @override
  String get changeRequestReject => 'Reject';

  @override
  String changeRequestBy(String name) {
    return 'Requested by $name';
  }

  @override
  String get changeRequestWithdraw => 'Withdraw request';

  @override
  String get changeRequestApproved => 'Change applied.';

  @override
  String get changeRequestRejected => 'Request rejected.';

  @override
  String get changeRequestDate => 'Date/time';

  @override
  String get changeRequestDuration => 'Duration';

  @override
  String get changeRequestPrice => 'Price';

  @override
  String get changeRequestNone => '—';

  @override
  String get staffRequireApproval => 'Time and price changes need approval';

  @override
  String get staffRequireApprovalHint =>
      'When on, staff request changes to an appointment\'s date, duration and price; they apply once you approve.';

  @override
  String get auditTitle => 'Activity log';

  @override
  String get auditEmpty => 'Nothing recorded yet.';

  @override
  String get auditHint =>
      'Every addition, change and deletion of payments, expenses, payouts and day closings. This list cannot be edited.';

  @override
  String get auditPayment => 'Payment';

  @override
  String get auditExpense => 'Expense';

  @override
  String get auditPayout => 'Payout';

  @override
  String get auditClosing => 'Day closing';

  @override
  String get auditInserted => 'added';

  @override
  String get auditUpdated => 'changed';

  @override
  String get auditDeleted => 'deleted';

  @override
  String get auditSystem => 'System';

  @override
  String get auditUnknownUser => 'Former staff';

  @override
  String get paymentDeleteConfirm =>
      'Delete this payment? The deletion shows in the activity log.';

  @override
  String get paymentDeleted => 'Payment deleted.';

  @override
  String get inventoryCategoryProduct => 'Retail';

  @override
  String get inventorySalePrice => 'Sale price';

  @override
  String get productSell => 'Sell product';

  @override
  String get productSaleTitle => 'Product sale';

  @override
  String get productSaleProduct => 'Product';

  @override
  String get productSaleOther => 'Other (type it)';

  @override
  String get productSaleName => 'Product name';

  @override
  String get productSaleUnitPrice => 'Unit price';

  @override
  String get productSaleTotal => 'Total';

  @override
  String get productSaleSaved => 'Sale recorded.';

  @override
  String productSaleInStock(int count) {
    return '$count in stock';
  }

  @override
  String reportsProductSalesIncluded(String amount) {
    return 'Includes $amount of product sales';
  }

  @override
  String get exportColumnProduct => 'Product';

  @override
  String get calendarTimelineView => 'Timeline';

  @override
  String get calendarListView => 'List';

  @override
  String get procedureLabel => 'Procedure';

  @override
  String get procedureTattoo => 'Tattoo';

  @override
  String get procedurePiercing => 'Piercing';

  @override
  String get procedureRemoval => 'Tattoo removal';

  @override
  String get piercingPlacement => 'Placement';

  @override
  String get piercingJewelry => 'Jewelry';

  @override
  String get removalSession => 'Session';

  @override
  String get removalTotalSessions => 'Total sessions';

  @override
  String get removalLaser => 'Laser settings';

  @override
  String removalSessionOfTotal(String session, String total) {
    return 'Session $session/$total';
  }

  @override
  String removalSessionNth(String session) {
    return 'Session $session';
  }

  @override
  String get formTemplatePiercing => 'Piercing Consent';

  @override
  String get formTemplateRemoval => 'Laser Removal Consent';

  @override
  String get formPiercingStatementAllergy =>
      'I have no known allergy to jewelry materials (nickel etc.).';

  @override
  String get formPiercingStatementHealing =>
      'I understand healing can take months and that I must follow the aftercare instructions.';

  @override
  String get formPiercingStatementNotPregnant =>
      'I am not pregnant or breastfeeding.';

  @override
  String get formRemovalStatementSessions =>
      'I understand full removal takes several sessions and the result is not guaranteed.';

  @override
  String get formRemovalStatementSun =>
      'I have not exposed the area to sun or tanning products in the last 4 weeks.';

  @override
  String get formRemovalStatementRisks =>
      'I understand blistering, scabbing, colour change and scarring can occur.';

  @override
  String get locationsTitle => 'Locations';

  @override
  String get locationsSubtitle => 'Add them if you have more than one';

  @override
  String get locationsEmpty =>
      'No locations yet. A single-location studio doesn\'t need them; once you add a second, appointments and finances split by location.';

  @override
  String get locationAdd => 'Add location';

  @override
  String get locationEdit => 'Edit location';

  @override
  String get locationName => 'Location name';

  @override
  String get locationAddress => 'Address (optional)';

  @override
  String get locationNameRequired => 'Location name is required';

  @override
  String get locationDeactivate => 'Deactivate';

  @override
  String get locationActivate => 'Activate';

  @override
  String get locationInactive => 'Inactive';

  @override
  String get locationLabel => 'Location';

  @override
  String get locationAll => 'All locations';

  @override
  String get locationNone => 'Not set';

  @override
  String get expenseLocationShared => 'Shared (all locations)';

  @override
  String get expensesSharedExcluded => 'Shared expenses not included';

  @override
  String reportsNetBranchBreakdown(Object expenses) {
    return 'Location expenses $expenses · shared expenses and payouts not included';
  }

  @override
  String dayClosingBranchesClosed(int closed, int total) {
    return '$closed of $total locations closed today';
  }

  @override
  String dayClosingUnassigned(Object amount) {
    return '$amount taken today has no location and is not in any location\'s count.';
  }

  @override
  String get staffHomeLocation => 'Home location';

  @override
  String payoutsAtLocation(Object collected, Object earned) {
    return 'At this location: collected $collected · share $earned';
  }

  @override
  String get expenseLocationSharedShort => 'Shared';

  @override
  String get serviceSupplies => 'Supplies used';

  @override
  String get serviceSuppliesHint =>
      'Deducted from stock when an appointment with this service is completed.';

  @override
  String get serviceSupplyAdd => 'Add supply';

  @override
  String get serviceSuppliesNone =>
      'No supplies with a tracked count in inventory yet.';

  @override
  String serviceSuppliesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count supplies',
      one: '1 supply',
    );
    return '$_temp0';
  }
}
