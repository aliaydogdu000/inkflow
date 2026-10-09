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
/// import 'l10n/app_localizations.dart';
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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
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

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'InkFlow'**
  String get appName;

  /// No description provided for @appSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tattoo Studio Management'**
  String get appSubtitle;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get signIn;

  /// No description provided for @signUp.
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get signUp;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get signOut;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get confirmPassword;

  /// No description provided for @noAccountPrompt.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account? '**
  String get noAccountPrompt;

  /// No description provided for @hasAccountPrompt.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? '**
  String get hasAccountPrompt;

  /// No description provided for @createYourAccount.
  ///
  /// In en, this message translates to:
  /// **'Create your account'**
  String get createYourAccount;

  /// No description provided for @validationEmailRequired.
  ///
  /// In en, this message translates to:
  /// **'Email address is required'**
  String get validationEmailRequired;

  /// No description provided for @validationEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address'**
  String get validationEmailInvalid;

  /// No description provided for @validationPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Password is required'**
  String get validationPasswordRequired;

  /// No description provided for @validationPasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters'**
  String get validationPasswordTooShort;

  /// No description provided for @validationConfirmPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Password confirmation is required'**
  String get validationConfirmPasswordRequired;

  /// No description provided for @validationPasswordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get validationPasswordsDoNotMatch;

  /// No description provided for @errorSignInFailed.
  ///
  /// In en, this message translates to:
  /// **'Sign in failed. Please try again.'**
  String get errorSignInFailed;

  /// No description provided for @errorSignUpFailed.
  ///
  /// In en, this message translates to:
  /// **'Sign up failed. Please try again.'**
  String get errorSignUpFailed;

  /// No description provided for @errorSignOutFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not sign out. Please try again.'**
  String get errorSignOutFailed;

  /// No description provided for @errorInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Invalid email or password.'**
  String get errorInvalidCredentials;

  /// No description provided for @errorEmailNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Your email has not been verified. Please check your inbox.'**
  String get errorEmailNotConfirmed;

  /// No description provided for @errorUserAlreadyRegistered.
  ///
  /// In en, this message translates to:
  /// **'This email is already registered.'**
  String get errorUserAlreadyRegistered;

  /// No description provided for @errorPasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password is too short. Must be at least 6 characters.'**
  String get errorPasswordTooShort;

  /// No description provided for @errorUnexpected.
  ///
  /// In en, this message translates to:
  /// **'An unexpected error occurred.'**
  String get errorUnexpected;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @resetPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset Password'**
  String get resetPasswordTitle;

  /// No description provided for @resetPasswordEmailPrompt.
  ///
  /// In en, this message translates to:
  /// **'Enter your email address and we will send you a verification code.'**
  String get resetPasswordEmailPrompt;

  /// No description provided for @resetPasswordSendCode.
  ///
  /// In en, this message translates to:
  /// **'Send Code'**
  String get resetPasswordSendCode;

  /// No description provided for @resetPasswordCodePrompt.
  ///
  /// In en, this message translates to:
  /// **'We sent a verification code to {email}. Enter it below along with your new password.'**
  String resetPasswordCodePrompt(String email);

  /// No description provided for @resetPasswordCode.
  ///
  /// In en, this message translates to:
  /// **'Verification code'**
  String get resetPasswordCode;

  /// No description provided for @resetPasswordNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get resetPasswordNewPassword;

  /// No description provided for @resetPasswordSubmit.
  ///
  /// In en, this message translates to:
  /// **'Update Password'**
  String get resetPasswordSubmit;

  /// No description provided for @resetPasswordBackToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Back to sign in'**
  String get resetPasswordBackToSignIn;

  /// No description provided for @validationCodeRequired.
  ///
  /// In en, this message translates to:
  /// **'Verification code is required'**
  String get validationCodeRequired;

  /// No description provided for @validationCodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter the code exactly as it appears in the email'**
  String get validationCodeInvalid;

  /// No description provided for @errorResetRequestFailed.
  ///
  /// In en, this message translates to:
  /// **'The code could not be sent. Please try again.'**
  String get errorResetRequestFailed;

  /// No description provided for @errorResetCodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'The code is invalid or has expired.'**
  String get errorResetCodeInvalid;

  /// No description provided for @errorResetFailed.
  ///
  /// In en, this message translates to:
  /// **'Your password could not be updated. Please try again.'**
  String get errorResetFailed;

  /// No description provided for @errorSamePassword.
  ///
  /// In en, this message translates to:
  /// **'That is already your current password, so nothing was changed. You are signed in.'**
  String get errorSamePassword;

  /// No description provided for @notificationChannelName.
  ///
  /// In en, this message translates to:
  /// **'Booking requests'**
  String get notificationChannelName;

  /// No description provided for @notificationChannelDescription.
  ///
  /// In en, this message translates to:
  /// **'Alerts about new booking requests for your studio.'**
  String get notificationChannelDescription;

  /// No description provided for @homeTitle.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get homeTitle;

  /// No description provided for @homeWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get homeWelcome;

  /// No description provided for @navCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get navCalendar;

  /// No description provided for @navCustomers.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get navCustomers;

  /// No description provided for @navInbox.
  ///
  /// In en, this message translates to:
  /// **'Inbox'**
  String get navInbox;

  /// No description provided for @navInventory.
  ///
  /// In en, this message translates to:
  /// **'Inventory'**
  String get navInventory;

  /// No description provided for @navFinance.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get navFinance;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @settingsLogout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get settingsLogout;

  /// No description provided for @searchCustomers.
  ///
  /// In en, this message translates to:
  /// **'Search customers...'**
  String get searchCustomers;

  /// No description provided for @addCustomer.
  ///
  /// In en, this message translates to:
  /// **'Add Customer'**
  String get addCustomer;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phone;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @noCustomersFound.
  ///
  /// In en, this message translates to:
  /// **'No customers found.'**
  String get noCustomersFound;

  /// No description provided for @validationNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Name is required'**
  String get validationNameRequired;

  /// No description provided for @customerAdded.
  ///
  /// In en, this message translates to:
  /// **'Customer added successfully.'**
  String get customerAdded;

  /// No description provided for @customerUpdated.
  ///
  /// In en, this message translates to:
  /// **'Customer updated successfully.'**
  String get customerUpdated;

  /// No description provided for @customerDeleted.
  ///
  /// In en, this message translates to:
  /// **'Customer deleted.'**
  String get customerDeleted;

  /// No description provided for @appointments.
  ///
  /// In en, this message translates to:
  /// **'Appointments'**
  String get appointments;

  /// No description provided for @addAppointment.
  ///
  /// In en, this message translates to:
  /// **'Add Appointment'**
  String get addAppointment;

  /// No description provided for @selectTime.
  ///
  /// In en, this message translates to:
  /// **'Select Time'**
  String get selectTime;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @notes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notes;

  /// No description provided for @selectCustomer.
  ///
  /// In en, this message translates to:
  /// **'Select Customer'**
  String get selectCustomer;

  /// No description provided for @statusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get statusPending;

  /// No description provided for @statusConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get statusConfirmed;

  /// No description provided for @statusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get statusCancelled;

  /// No description provided for @statusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get statusCompleted;

  /// No description provided for @statusNoShow.
  ///
  /// In en, this message translates to:
  /// **'No-show'**
  String get statusNoShow;

  /// No description provided for @noAppointmentsToday.
  ///
  /// In en, this message translates to:
  /// **'No appointments scheduled for this day.'**
  String get noAppointmentsToday;

  /// No description provided for @validationCustomerRequired.
  ///
  /// In en, this message translates to:
  /// **'Please select a customer'**
  String get validationCustomerRequired;

  /// No description provided for @validationTimeRequired.
  ///
  /// In en, this message translates to:
  /// **'Please select a time'**
  String get validationTimeRequired;

  /// No description provided for @appointmentAdded.
  ///
  /// In en, this message translates to:
  /// **'Appointment scheduled successfully.'**
  String get appointmentAdded;

  /// No description provided for @appointmentStatusUpdated.
  ///
  /// In en, this message translates to:
  /// **'Appointment status updated.'**
  String get appointmentStatusUpdated;

  /// No description provided for @appointmentDeleted.
  ///
  /// In en, this message translates to:
  /// **'Appointment cancelled.'**
  String get appointmentDeleted;

  /// No description provided for @appointmentDeleteOrCancel.
  ///
  /// In en, this message translates to:
  /// **'Delete / Cancel'**
  String get appointmentDeleteOrCancel;

  /// No description provided for @questionAdult.
  ///
  /// In en, this message translates to:
  /// **'I am over 18 years old.'**
  String get questionAdult;

  /// No description provided for @questionBloodDisease.
  ///
  /// In en, this message translates to:
  /// **'I do not have any blood-borne diseases (Hepatitis, HIV, etc.).'**
  String get questionBloodDisease;

  /// No description provided for @questionSkinDisease.
  ///
  /// In en, this message translates to:
  /// **'I do not have diabetes, keloids, or any skin allergies.'**
  String get questionSkinDisease;

  /// No description provided for @questionSterile.
  ///
  /// In en, this message translates to:
  /// **'I confirm that the materials used are sterile.'**
  String get questionSterile;

  /// No description provided for @signature.
  ///
  /// In en, this message translates to:
  /// **'Signature'**
  String get signature;

  /// No description provided for @clearSignature.
  ///
  /// In en, this message translates to:
  /// **'Clear Signature'**
  String get clearSignature;

  /// No description provided for @confirmAndSubmit.
  ///
  /// In en, this message translates to:
  /// **'Confirm and Submit'**
  String get confirmAndSubmit;

  /// No description provided for @consentValidationSignatureRequired.
  ///
  /// In en, this message translates to:
  /// **'Please provide your signature.'**
  String get consentValidationSignatureRequired;

  /// No description provided for @consentFormSaved.
  ///
  /// In en, this message translates to:
  /// **'Consent form saved successfully.'**
  String get consentFormSaved;

  /// No description provided for @noNewRequests.
  ///
  /// In en, this message translates to:
  /// **'No new requests.'**
  String get noNewRequests;

  /// No description provided for @notSpecified.
  ///
  /// In en, this message translates to:
  /// **'Not specified'**
  String get notSpecified;

  /// No description provided for @preferredDate.
  ///
  /// In en, this message translates to:
  /// **'Preferred Date'**
  String get preferredDate;

  /// No description provided for @tattooDescription.
  ///
  /// In en, this message translates to:
  /// **'Tattoo Description'**
  String get tattooDescription;

  /// No description provided for @approve.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get approve;

  /// No description provided for @decline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get decline;

  /// No description provided for @inventory.
  ///
  /// In en, this message translates to:
  /// **'Inventory'**
  String get inventory;

  /// No description provided for @addInk.
  ///
  /// In en, this message translates to:
  /// **'Add Item'**
  String get addInk;

  /// No description provided for @brand.
  ///
  /// In en, this message translates to:
  /// **'Brand'**
  String get brand;

  /// No description provided for @itemName.
  ///
  /// In en, this message translates to:
  /// **'Item Name'**
  String get itemName;

  /// No description provided for @lotNumber.
  ///
  /// In en, this message translates to:
  /// **'Lot Number'**
  String get lotNumber;

  /// No description provided for @expirationDate.
  ///
  /// In en, this message translates to:
  /// **'Expiration Date'**
  String get expirationDate;

  /// No description provided for @hexColor.
  ///
  /// In en, this message translates to:
  /// **'Hex Color'**
  String get hexColor;

  /// No description provided for @finance.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get finance;

  /// No description provided for @monthlyRevenue.
  ///
  /// In en, this message translates to:
  /// **'Monthly Revenue'**
  String get monthlyRevenue;

  /// No description provided for @paymentHistory.
  ///
  /// In en, this message translates to:
  /// **'Payment History'**
  String get paymentHistory;

  /// No description provided for @takePayment.
  ///
  /// In en, this message translates to:
  /// **'Take Payment'**
  String get takePayment;

  /// No description provided for @selectUsedInks.
  ///
  /// In en, this message translates to:
  /// **'Select Used Inks'**
  String get selectUsedInks;

  /// No description provided for @amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amount;

  /// No description provided for @paymentType.
  ///
  /// In en, this message translates to:
  /// **'Payment Type'**
  String get paymentType;

  /// No description provided for @paymentMethod.
  ///
  /// In en, this message translates to:
  /// **'Payment Method'**
  String get paymentMethod;

  /// No description provided for @fullPayment.
  ///
  /// In en, this message translates to:
  /// **'Full Payment'**
  String get fullPayment;

  /// No description provided for @deposit.
  ///
  /// In en, this message translates to:
  /// **'Deposit'**
  String get deposit;

  /// No description provided for @cash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get cash;

  /// No description provided for @creditCard.
  ///
  /// In en, this message translates to:
  /// **'Credit Card'**
  String get creditCard;

  /// No description provided for @bankTransfer.
  ///
  /// In en, this message translates to:
  /// **'Bank transfer'**
  String get bankTransfer;

  /// No description provided for @paymentAddMethod.
  ///
  /// In en, this message translates to:
  /// **'Add another method'**
  String get paymentAddMethod;

  /// No description provided for @paymentRemoveMethod.
  ///
  /// In en, this message translates to:
  /// **'Remove this method'**
  String get paymentRemoveMethod;

  /// No description provided for @paymentSplitTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get paymentSplitTotal;

  /// No description provided for @paymentByMethod.
  ///
  /// In en, this message translates to:
  /// **'By method'**
  String get paymentByMethod;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @validationExpirationDateRequired.
  ///
  /// In en, this message translates to:
  /// **'Please select an expiration date'**
  String get validationExpirationDateRequired;

  /// No description provided for @subscriptionCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not verify your subscription. Please check your connection and try again.'**
  String get subscriptionCheckFailed;

  /// No description provided for @paywallTitle.
  ///
  /// In en, this message translates to:
  /// **'InkFlow Pro'**
  String get paywallTitle;

  /// No description provided for @paywallHeadline.
  ///
  /// In en, this message translates to:
  /// **'Unlock your studio\'s full potential'**
  String get paywallHeadline;

  /// No description provided for @paywallFeatureAppointments.
  ///
  /// In en, this message translates to:
  /// **'Unlimited appointments & customers'**
  String get paywallFeatureAppointments;

  /// No description provided for @paywallFeatureConsent.
  ///
  /// In en, this message translates to:
  /// **'Digital consent forms with e-signature'**
  String get paywallFeatureConsent;

  /// No description provided for @paywallFeatureInventory.
  ///
  /// In en, this message translates to:
  /// **'Ink inventory, lot & expiry tracking'**
  String get paywallFeatureInventory;

  /// No description provided for @paywallFeatureFinance.
  ///
  /// In en, this message translates to:
  /// **'Payments & finance overview'**
  String get paywallFeatureFinance;

  /// No description provided for @paywallMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get paywallMonthly;

  /// No description provided for @paywallYearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get paywallYearly;

  /// No description provided for @paywallBestValue.
  ///
  /// In en, this message translates to:
  /// **'Best value'**
  String get paywallBestValue;

  /// No description provided for @paywallPriceAtCheckout.
  ///
  /// In en, this message translates to:
  /// **'Price shown at checkout'**
  String get paywallPriceAtCheckout;

  /// No description provided for @paywallSubscribe.
  ///
  /// In en, this message translates to:
  /// **'Subscribe'**
  String get paywallSubscribe;

  /// No description provided for @paywallRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore Purchases'**
  String get paywallRestore;

  /// No description provided for @paywallTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms of Use'**
  String get paywallTerms;

  /// No description provided for @paywallPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get paywallPrivacy;

  /// No description provided for @paywallErrorStoreNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'The store is not available in this build.'**
  String get paywallErrorStoreNotConfigured;

  /// No description provided for @paywallErrorPurchaseFailed.
  ///
  /// In en, this message translates to:
  /// **'Purchase failed. Please try again.'**
  String get paywallErrorPurchaseFailed;

  /// No description provided for @paywallErrorRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Restore failed. Please try again.'**
  String get paywallErrorRestoreFailed;

  /// No description provided for @paywallErrorNothingToRestore.
  ///
  /// In en, this message translates to:
  /// **'No active subscription found to restore.'**
  String get paywallErrorNothingToRestore;

  /// No description provided for @settingsAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get settingsAccount;

  /// No description provided for @settingsStudio.
  ///
  /// In en, this message translates to:
  /// **'Studio'**
  String get settingsStudio;

  /// No description provided for @settingsStudioName.
  ///
  /// In en, this message translates to:
  /// **'Studio Name'**
  String get settingsStudioName;

  /// No description provided for @settingsStudioLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load studio info'**
  String get settingsStudioLoadFailed;

  /// No description provided for @settingsStudioUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update studio info. Please try again.'**
  String get settingsStudioUpdateFailed;

  /// No description provided for @settingsSubscription.
  ///
  /// In en, this message translates to:
  /// **'Subscription'**
  String get settingsSubscription;

  /// No description provided for @settingsSubscriptionStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get settingsSubscriptionStatus;

  /// No description provided for @settingsSubscriptionActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get settingsSubscriptionActive;

  /// No description provided for @settingsSubscriptionExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get settingsSubscriptionExpired;

  /// No description provided for @settingsSubscriptionTrial.
  ///
  /// In en, this message translates to:
  /// **'Trial — {days} days left'**
  String settingsSubscriptionTrial(int days);

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic (device language)'**
  String get settingsLanguageAutomatic;

  /// No description provided for @languageTurkish.
  ///
  /// In en, this message translates to:
  /// **'Türkçe'**
  String get languageTurkish;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @settingsCurrency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get settingsCurrency;

  /// No description provided for @currencyTRY.
  ///
  /// In en, this message translates to:
  /// **'Turkish Lira'**
  String get currencyTRY;

  /// No description provided for @currencyUSD.
  ///
  /// In en, this message translates to:
  /// **'US Dollar'**
  String get currencyUSD;

  /// No description provided for @currencyEUR.
  ///
  /// In en, this message translates to:
  /// **'Euro'**
  String get currencyEUR;

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @settingsTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'Automatic (device setting)'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @settingsBookingLink.
  ///
  /// In en, this message translates to:
  /// **'Public Booking Link'**
  String get settingsBookingLink;

  /// No description provided for @bookingLinkExplain.
  ///
  /// In en, this message translates to:
  /// **'Share this link so customers can request an appointment themselves. It works well in your Instagram bio; the QR code is handy in the studio or on a card.'**
  String get bookingLinkExplain;

  /// No description provided for @bookingChannelPrompt.
  ///
  /// In en, this message translates to:
  /// **'Where will you share it?'**
  String get bookingChannelPrompt;

  /// No description provided for @bookingChannelGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get bookingChannelGeneral;

  /// No description provided for @bookingChannelInstagram.
  ///
  /// In en, this message translates to:
  /// **'Instagram'**
  String get bookingChannelInstagram;

  /// No description provided for @bookingChannelWhatsapp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get bookingChannelWhatsapp;

  /// No description provided for @bookingChannelQr.
  ///
  /// In en, this message translates to:
  /// **'QR code'**
  String get bookingChannelQr;

  /// No description provided for @inboxSourceLabel.
  ///
  /// In en, this message translates to:
  /// **'via {source}'**
  String inboxSourceLabel(String source);

  /// No description provided for @bookingLinkCopyForBio.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get bookingLinkCopyForBio;

  /// No description provided for @bookingLinkShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get bookingLinkShare;

  /// No description provided for @bookingLinkShareText.
  ///
  /// In en, this message translates to:
  /// **'Book an appointment at {studio}: {url}'**
  String bookingLinkShareText(String studio, String url);

  /// No description provided for @settingsBookingLinkCopied.
  ///
  /// In en, this message translates to:
  /// **'Booking link copied to clipboard'**
  String get settingsBookingLinkCopied;

  /// No description provided for @customersAnonymizeDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Erase Personal Data'**
  String get customersAnonymizeDialogTitle;

  /// No description provided for @customersAnonymizeDialogBody.
  ///
  /// In en, this message translates to:
  /// **'This will permanently remove {name}\'s name, email, and phone number (GDPR / KVKK right to erasure). Their appointment and payment history is kept for business records, but will no longer show personal details. This cannot be undone.'**
  String customersAnonymizeDialogBody(String name);

  /// No description provided for @customersAnonymizeConfirm.
  ///
  /// In en, this message translates to:
  /// **'Erase Data'**
  String get customersAnonymizeConfirm;

  /// No description provided for @dataPrivacyConsent.
  ///
  /// In en, this message translates to:
  /// **'Data Privacy'**
  String get dataPrivacyConsent;

  /// No description provided for @consentRegionTR.
  ///
  /// In en, this message translates to:
  /// **'6698 sayılı KVKK kapsamında kişisel verilerimin bu stüdyo tarafından işlenmesini onaylıyorum.'**
  String get consentRegionTR;

  /// No description provided for @consentRegionEU.
  ///
  /// In en, this message translates to:
  /// **'I consent to the processing of my personal data by this studio in accordance with the GDPR.'**
  String get consentRegionEU;

  /// No description provided for @consentRegionUS.
  ///
  /// In en, this message translates to:
  /// **'I acknowledge this studio\'s health information handling practices for my personal data.'**
  String get consentRegionUS;

  /// No description provided for @navStaff.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get navStaff;

  /// No description provided for @staffInviteArtist.
  ///
  /// In en, this message translates to:
  /// **'Invite Artist'**
  String get staffInviteArtist;

  /// No description provided for @staffArtistName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get staffArtistName;

  /// No description provided for @staffArtistEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get staffArtistEmail;

  /// No description provided for @staffInviteSent.
  ///
  /// In en, this message translates to:
  /// **'Invite sent.'**
  String get staffInviteSent;

  /// No description provided for @staffInviteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send invite.'**
  String get staffInviteFailed;

  /// No description provided for @staffInviteEmailNotSent.
  ///
  /// In en, this message translates to:
  /// **'Invite saved, but the email could not be delivered. Verify a custom domain in Resend to email invitees, or share the sign-up instructions manually.'**
  String get staffInviteEmailNotSent;

  /// No description provided for @staffRoleOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get staffRoleOwner;

  /// No description provided for @staffRoleArtist.
  ///
  /// In en, this message translates to:
  /// **'Artist'**
  String get staffRoleArtist;

  /// No description provided for @staffStatusInvited.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get staffStatusInvited;

  /// No description provided for @staffChangeRole.
  ///
  /// In en, this message translates to:
  /// **'Change Role'**
  String get staffChangeRole;

  /// No description provided for @staffCommission.
  ///
  /// In en, this message translates to:
  /// **'Commission'**
  String get staffCommission;

  /// No description provided for @staffSetCommission.
  ///
  /// In en, this message translates to:
  /// **'Set Commission'**
  String get staffSetCommission;

  /// No description provided for @staffCommissionRate.
  ///
  /// In en, this message translates to:
  /// **'Commission rate (%)'**
  String get staffCommissionRate;

  /// No description provided for @staffCommissionUpdated.
  ///
  /// In en, this message translates to:
  /// **'Commission rate updated.'**
  String get staffCommissionUpdated;

  /// No description provided for @validationCommissionInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a value between 0 and 100'**
  String get validationCommissionInvalid;

  /// No description provided for @staffRemoveArtist.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get staffRemoveArtist;

  /// No description provided for @staffRemoveConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove Staff Member'**
  String get staffRemoveConfirmTitle;

  /// No description provided for @staffRemoveConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'{name} will be removed from this studio. This cannot be undone.'**
  String staffRemoveConfirmMessage(String name);

  /// No description provided for @staffWorkingHours.
  ///
  /// In en, this message translates to:
  /// **'Working Hours'**
  String get staffWorkingHours;

  /// No description provided for @staffEditWorkingHours.
  ///
  /// In en, this message translates to:
  /// **'Edit Working Hours'**
  String get staffEditWorkingHours;

  /// No description provided for @staffDayMon.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get staffDayMon;

  /// No description provided for @staffDayTue.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get staffDayTue;

  /// No description provided for @staffDayWed.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get staffDayWed;

  /// No description provided for @staffDayThu.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get staffDayThu;

  /// No description provided for @staffDayFri.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get staffDayFri;

  /// No description provided for @staffDaySat.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get staffDaySat;

  /// No description provided for @staffDaySun.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get staffDaySun;

  /// No description provided for @staffEmptyState.
  ///
  /// In en, this message translates to:
  /// **'No staff yet.'**
  String get staffEmptyState;

  /// No description provided for @selectArtist.
  ///
  /// In en, this message translates to:
  /// **'Assigned Artist (optional)'**
  String get selectArtist;

  /// No description provided for @filterAllArtists.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAllArtists;

  /// No description provided for @validationArtistNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Name is required'**
  String get validationArtistNameRequired;

  /// No description provided for @validationArtistEmailRequired.
  ///
  /// In en, this message translates to:
  /// **'Email is required'**
  String get validationArtistEmailRequired;

  /// No description provided for @financeTabOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get financeTabOverview;

  /// No description provided for @financeTabPayments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get financeTabPayments;

  /// No description provided for @financeTabExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get financeTabExpenses;

  /// No description provided for @expensesTotalThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Expenses this month'**
  String get expensesTotalThisMonth;

  /// No description provided for @expensesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No expenses recorded yet.'**
  String get expensesEmpty;

  /// No description provided for @addExpense.
  ///
  /// In en, this message translates to:
  /// **'Add Expense'**
  String get addExpense;

  /// No description provided for @expenseAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get expenseAmount;

  /// No description provided for @expenseDescriptionOptional.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get expenseDescriptionOptional;

  /// No description provided for @expenseCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get expenseCategory;

  /// No description provided for @expenseDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get expenseDate;

  /// No description provided for @expenseAdded.
  ///
  /// In en, this message translates to:
  /// **'Expense added.'**
  String get expenseAdded;

  /// No description provided for @expenseDeleted.
  ///
  /// In en, this message translates to:
  /// **'Expense deleted.'**
  String get expenseDeleted;

  /// No description provided for @deleteExpenseTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Expense'**
  String get deleteExpenseTitle;

  /// No description provided for @deleteExpenseConfirm.
  ///
  /// In en, this message translates to:
  /// **'This expense will be permanently deleted.'**
  String get deleteExpenseConfirm;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @validationAmountRequired.
  ///
  /// In en, this message translates to:
  /// **'Amount is required'**
  String get validationAmountRequired;

  /// No description provided for @validationAmountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid amount'**
  String get validationAmountInvalid;

  /// No description provided for @expenseCategoryRent.
  ///
  /// In en, this message translates to:
  /// **'Rent'**
  String get expenseCategoryRent;

  /// No description provided for @expenseCategorySupplies.
  ///
  /// In en, this message translates to:
  /// **'Supplies'**
  String get expenseCategorySupplies;

  /// No description provided for @expenseCategoryEquipment.
  ///
  /// In en, this message translates to:
  /// **'Equipment'**
  String get expenseCategoryEquipment;

  /// No description provided for @expenseCategorySalary.
  ///
  /// In en, this message translates to:
  /// **'Salary'**
  String get expenseCategorySalary;

  /// No description provided for @expenseCategoryUtilities.
  ///
  /// In en, this message translates to:
  /// **'Utilities'**
  String get expenseCategoryUtilities;

  /// No description provided for @expenseCategoryMarketing.
  ///
  /// In en, this message translates to:
  /// **'Marketing'**
  String get expenseCategoryMarketing;

  /// No description provided for @expenseCategoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get expenseCategoryOther;

  /// No description provided for @appointmentPriceOptional.
  ///
  /// In en, this message translates to:
  /// **'Agreed price (optional)'**
  String get appointmentPriceOptional;

  /// No description provided for @balanceDue.
  ///
  /// In en, this message translates to:
  /// **'Balance due'**
  String get balanceDue;

  /// No description provided for @balanceTotalAgreed.
  ///
  /// In en, this message translates to:
  /// **'Total agreed'**
  String get balanceTotalAgreed;

  /// No description provided for @balanceTotalPaid.
  ///
  /// In en, this message translates to:
  /// **'Total paid'**
  String get balanceTotalPaid;

  /// No description provided for @balanceSettled.
  ///
  /// In en, this message translates to:
  /// **'No outstanding balance'**
  String get balanceSettled;

  /// No description provided for @settingsServices.
  ///
  /// In en, this message translates to:
  /// **'Services & Prices'**
  String get settingsServices;

  /// No description provided for @settingsServicesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Price list used on new appointments'**
  String get settingsServicesSubtitle;

  /// No description provided for @servicesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No services yet. Add the work you offer so prices fill in automatically on new appointments.'**
  String get servicesEmpty;

  /// No description provided for @serviceAdd.
  ///
  /// In en, this message translates to:
  /// **'Add Service'**
  String get serviceAdd;

  /// No description provided for @serviceEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit Service'**
  String get serviceEdit;

  /// No description provided for @serviceName.
  ///
  /// In en, this message translates to:
  /// **'Service name'**
  String get serviceName;

  /// No description provided for @serviceNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Service name is required'**
  String get serviceNameRequired;

  /// No description provided for @servicePriceOptional.
  ///
  /// In en, this message translates to:
  /// **'Default price (optional)'**
  String get servicePriceOptional;

  /// No description provided for @servicePriceVaries.
  ///
  /// In en, this message translates to:
  /// **'Price varies'**
  String get servicePriceVaries;

  /// No description provided for @serviceDurationOptional.
  ///
  /// In en, this message translates to:
  /// **'Duration in minutes (optional)'**
  String get serviceDurationOptional;

  /// No description provided for @serviceDurationMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String serviceDurationMinutes(int minutes);

  /// No description provided for @serviceActivate.
  ///
  /// In en, this message translates to:
  /// **'Activate'**
  String get serviceActivate;

  /// No description provided for @serviceDeactivate.
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get serviceDeactivate;

  /// No description provided for @serviceDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Service'**
  String get serviceDeleteTitle;

  /// No description provided for @serviceDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'The service will be removed from the picker. Past appointments keep their recorded price.'**
  String get serviceDeleteConfirm;

  /// No description provided for @appointmentService.
  ///
  /// In en, this message translates to:
  /// **'Service (optional)'**
  String get appointmentService;

  /// No description provided for @appointmentServiceNone.
  ///
  /// In en, this message translates to:
  /// **'No service'**
  String get appointmentServiceNone;

  /// No description provided for @appointmentServiceLabel.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get appointmentServiceLabel;

  /// No description provided for @financeNoPayments.
  ///
  /// In en, this message translates to:
  /// **'No payments yet.'**
  String get financeNoPayments;

  /// No description provided for @reportsPeriodThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This Month'**
  String get reportsPeriodThisMonth;

  /// No description provided for @reportsPeriodLastMonth.
  ///
  /// In en, this message translates to:
  /// **'Last Month'**
  String get reportsPeriodLastMonth;

  /// No description provided for @reportsPeriodLast6Months.
  ///
  /// In en, this message translates to:
  /// **'Last 6 Months'**
  String get reportsPeriodLast6Months;

  /// No description provided for @reportsRevenueTrend.
  ///
  /// In en, this message translates to:
  /// **'Revenue Trend'**
  String get reportsRevenueTrend;

  /// No description provided for @reportsPeriodRevenue.
  ///
  /// In en, this message translates to:
  /// **'Revenue'**
  String get reportsPeriodRevenue;

  /// No description provided for @reportsOccupancy.
  ///
  /// In en, this message translates to:
  /// **'Occupancy'**
  String get reportsOccupancy;

  /// No description provided for @reportsBusyDays.
  ///
  /// In en, this message translates to:
  /// **'{busy} of {open} open days booked'**
  String reportsBusyDays(int busy, int open);

  /// No description provided for @reportsNoShowRate.
  ///
  /// In en, this message translates to:
  /// **'No-show Rate'**
  String get reportsNoShowRate;

  /// No description provided for @reportsAppointmentsPerDay.
  ///
  /// In en, this message translates to:
  /// **'Appointments per Day'**
  String get reportsAppointmentsPerDay;

  /// No description provided for @reportsTopInks.
  ///
  /// In en, this message translates to:
  /// **'Most Used Inks'**
  String get reportsTopInks;

  /// No description provided for @reportsUsageCount.
  ///
  /// In en, this message translates to:
  /// **'{count} uses'**
  String reportsUsageCount(int count);

  /// No description provided for @reportsNoData.
  ///
  /// In en, this message translates to:
  /// **'No data for this period'**
  String get reportsNoData;

  /// No description provided for @navMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get navMore;

  /// No description provided for @appointmentPhoto.
  ///
  /// In en, this message translates to:
  /// **'Tattoo Photo'**
  String get appointmentPhoto;

  /// No description provided for @photoOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get photoOptional;

  /// No description provided for @addPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add Photo'**
  String get addPhoto;

  /// No description provided for @changePhoto.
  ///
  /// In en, this message translates to:
  /// **'Add/Change Photo'**
  String get changePhoto;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take Photo'**
  String get takePhoto;

  /// No description provided for @chooseFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from Gallery'**
  String get chooseFromGallery;

  /// No description provided for @removePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove Photo'**
  String get removePhoto;

  /// No description provided for @photoUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'The photo could not be uploaded — the appointment was saved without it.'**
  String get photoUploadFailed;

  /// No description provided for @photoUpdated.
  ///
  /// In en, this message translates to:
  /// **'Photo updated.'**
  String get photoUpdated;

  /// No description provided for @requestDetail.
  ///
  /// In en, this message translates to:
  /// **'Request Details'**
  String get requestDetail;

  /// No description provided for @appointmentDetail.
  ///
  /// In en, this message translates to:
  /// **'Appointment Details'**
  String get appointmentDetail;

  /// No description provided for @dashboardTodayAppointments.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Appointments'**
  String get dashboardTodayAppointments;

  /// No description provided for @dashboardMonthRevenue.
  ///
  /// In en, this message translates to:
  /// **'This Month\'s Revenue'**
  String get dashboardMonthRevenue;

  /// No description provided for @dashboardPendingRequests.
  ///
  /// In en, this message translates to:
  /// **'Pending Requests'**
  String get dashboardPendingRequests;

  /// No description provided for @customerDetail.
  ///
  /// In en, this message translates to:
  /// **'Customer Details'**
  String get customerDetail;

  /// No description provided for @customerNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get customerNotes;

  /// No description provided for @customerNewBadge.
  ///
  /// In en, this message translates to:
  /// **'NEW'**
  String get customerNewBadge;

  /// No description provided for @customersSort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get customersSort;

  /// No description provided for @sortAZ.
  ///
  /// In en, this message translates to:
  /// **'Name A → Z'**
  String get sortAZ;

  /// No description provided for @sortZA.
  ///
  /// In en, this message translates to:
  /// **'Name Z → A'**
  String get sortZA;

  /// No description provided for @sortNewestFirst.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get sortNewestFirst;

  /// No description provided for @sortOldestFirst.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get sortOldestFirst;

  /// No description provided for @paymentStatusPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paymentStatusPaid;

  /// No description provided for @paymentStatusUnpaid.
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get paymentStatusUnpaid;

  /// No description provided for @paymentStatusPartial.
  ///
  /// In en, this message translates to:
  /// **'Partially paid'**
  String get paymentStatusPartial;

  /// No description provided for @inkExpiredBadge.
  ///
  /// In en, this message translates to:
  /// **'EXPIRED'**
  String get inkExpiredBadge;

  /// No description provided for @inkExpiredWarning.
  ///
  /// In en, this message translates to:
  /// **'Warning: this ink\'s expiration date has passed (REACH). Make sure you really want to use it.'**
  String get inkExpiredWarning;

  /// No description provided for @noInksInInventory.
  ///
  /// In en, this message translates to:
  /// **'No items found in inventory.'**
  String get noInksInInventory;

  /// No description provided for @searchInventory.
  ///
  /// In en, this message translates to:
  /// **'Search inventory...'**
  String get searchInventory;

  /// No description provided for @searchStaff.
  ///
  /// In en, this message translates to:
  /// **'Search staff...'**
  String get searchStaff;

  /// No description provided for @formTemplateIntake.
  ///
  /// In en, this message translates to:
  /// **'Health & Intake Form'**
  String get formTemplateIntake;

  /// No description provided for @formTemplateGuardian.
  ///
  /// In en, this message translates to:
  /// **'Guardian Consent'**
  String get formTemplateGuardian;

  /// No description provided for @formTemplatePhotoRelease.
  ///
  /// In en, this message translates to:
  /// **'Photo Release'**
  String get formTemplatePhotoRelease;

  /// No description provided for @formTemplateAftercare.
  ///
  /// In en, this message translates to:
  /// **'Aftercare Acknowledgment'**
  String get formTemplateAftercare;

  /// No description provided for @formsSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Consent Forms'**
  String get formsSheetTitle;

  /// No description provided for @formStatusFilled.
  ///
  /// In en, this message translates to:
  /// **'Filled'**
  String get formStatusFilled;

  /// No description provided for @formStatusNotFilled.
  ///
  /// In en, this message translates to:
  /// **'Not filled'**
  String get formStatusNotFilled;

  /// No description provided for @formsChipLabel.
  ///
  /// In en, this message translates to:
  /// **'Forms {filled}/{total}'**
  String formsChipLabel(int filled, int total);

  /// No description provided for @formGuardianName.
  ///
  /// In en, this message translates to:
  /// **'Guardian full name'**
  String get formGuardianName;

  /// No description provided for @formGuardianRelationship.
  ///
  /// In en, this message translates to:
  /// **'Relationship to client'**
  String get formGuardianRelationship;

  /// No description provided for @formGuardianStatementLegal.
  ///
  /// In en, this message translates to:
  /// **'I am the legal guardian of the client.'**
  String get formGuardianStatementLegal;

  /// No description provided for @formGuardianStatementConsent.
  ///
  /// In en, this message translates to:
  /// **'I consent to this procedure being performed on the minor in my care.'**
  String get formGuardianStatementConsent;

  /// No description provided for @formPhotoStatementProcedure.
  ///
  /// In en, this message translates to:
  /// **'I allow photos of my tattoo/procedure to be taken.'**
  String get formPhotoStatementProcedure;

  /// No description provided for @formPhotoStatementSocial.
  ///
  /// In en, this message translates to:
  /// **'I allow these photos to be used on the studio\'s social media and portfolio.'**
  String get formPhotoStatementSocial;

  /// No description provided for @formPhotoStatementFace.
  ///
  /// In en, this message translates to:
  /// **'I allow my face to be visible in shared photos.'**
  String get formPhotoStatementFace;

  /// No description provided for @formFieldOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get formFieldOptional;

  /// No description provided for @formAftercareStatementReceived.
  ///
  /// In en, this message translates to:
  /// **'I have received and understood the aftercare instructions.'**
  String get formAftercareStatementReceived;

  /// No description provided for @formAftercareStatementRisks.
  ///
  /// In en, this message translates to:
  /// **'I understand the healing risks if aftercare instructions are not followed.'**
  String get formAftercareStatementRisks;

  /// No description provided for @formValidationAllRequired.
  ///
  /// In en, this message translates to:
  /// **'Please complete all required fields.'**
  String get formValidationAllRequired;

  /// No description provided for @inkExpiringBadge.
  ///
  /// In en, this message translates to:
  /// **'EXPIRING'**
  String get inkExpiringBadge;

  /// No description provided for @financeTabPayouts.
  ///
  /// In en, this message translates to:
  /// **'Payouts'**
  String get financeTabPayouts;

  /// No description provided for @payoutsOutstanding.
  ///
  /// In en, this message translates to:
  /// **'Outstanding payouts'**
  String get payoutsOutstanding;

  /// No description provided for @payoutsCollected.
  ///
  /// In en, this message translates to:
  /// **'Collected'**
  String get payoutsCollected;

  /// No description provided for @payoutsEarned.
  ///
  /// In en, this message translates to:
  /// **'Earned'**
  String get payoutsEarned;

  /// No description provided for @payoutsPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get payoutsPaid;

  /// No description provided for @payoutsBalance.
  ///
  /// In en, this message translates to:
  /// **'Outstanding'**
  String get payoutsBalance;

  /// No description provided for @payoutsPay.
  ///
  /// In en, this message translates to:
  /// **'Pay'**
  String get payoutsPay;

  /// No description provided for @payoutsRecordTitle.
  ///
  /// In en, this message translates to:
  /// **'Record payout'**
  String get payoutsRecordTitle;

  /// No description provided for @payoutsNote.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get payoutsNote;

  /// No description provided for @payoutsHistory.
  ///
  /// In en, this message translates to:
  /// **'Payouts'**
  String get payoutsHistory;

  /// No description provided for @payoutsHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No payouts yet.'**
  String get payoutsHistoryEmpty;

  /// No description provided for @payoutsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No artist has earnings yet. Commission rates are set on the Staff screen.'**
  String get payoutsEmpty;

  /// No description provided for @payoutsDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this payout?'**
  String get payoutsDeleteConfirm;

  /// No description provided for @payoutsFootnote.
  ///
  /// In en, this message translates to:
  /// **'Earnings are calculated from collected payments at the commission rate in effect when each was taken. Outstanding covers all time.'**
  String get payoutsFootnote;

  /// No description provided for @payoutsPreviousMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get payoutsPreviousMonth;

  /// No description provided for @payoutsNextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get payoutsNextMonth;

  /// No description provided for @appointmentDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get appointmentDuration;

  /// No description provided for @appointmentDurationNone.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get appointmentDurationNone;

  /// No description provided for @durationMinutesShort.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String durationMinutesShort(int minutes);

  /// No description provided for @durationHoursShort.
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String durationHoursShort(int hours);

  /// No description provided for @durationHoursMinutesShort.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String durationHoursMinutesShort(int hours, int minutes);

  /// No description provided for @appointmentConflictTitle.
  ///
  /// In en, this message translates to:
  /// **'Time conflict'**
  String get appointmentConflictTitle;

  /// No description provided for @appointmentConflictBody.
  ///
  /// In en, this message translates to:
  /// **'This artist already has an appointment at this time:'**
  String get appointmentConflictBody;

  /// No description provided for @appointmentConflictSaveAnyway.
  ///
  /// In en, this message translates to:
  /// **'Save anyway'**
  String get appointmentConflictSaveAnyway;

  /// No description provided for @appointmentChangeDuration.
  ///
  /// In en, this message translates to:
  /// **'Change duration'**
  String get appointmentChangeDuration;

  /// No description provided for @reportsNet.
  ///
  /// In en, this message translates to:
  /// **'Net (revenue − expenses − payouts)'**
  String get reportsNet;

  /// No description provided for @reportsNetBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Expenses {expenses} · Payouts {payouts}'**
  String reportsNetBreakdown(String expenses, String payouts);

  /// No description provided for @dayClosingTitle.
  ///
  /// In en, this message translates to:
  /// **'End of day'**
  String get dayClosingTitle;

  /// No description provided for @dayClosingOpenToday.
  ///
  /// In en, this message translates to:
  /// **'Today is not closed yet'**
  String get dayClosingOpenToday;

  /// No description provided for @dayClosingClosedToday.
  ///
  /// In en, this message translates to:
  /// **'Closed today · difference {difference}'**
  String dayClosingClosedToday(String difference);

  /// No description provided for @dayClosingClose.
  ///
  /// In en, this message translates to:
  /// **'Close day'**
  String get dayClosingClose;

  /// No description provided for @dayClosingHistory.
  ///
  /// In en, this message translates to:
  /// **'Closing history'**
  String get dayClosingHistory;

  /// No description provided for @dayClosingHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No closings yet.'**
  String get dayClosingHistoryEmpty;

  /// No description provided for @dayClosingSystem.
  ///
  /// In en, this message translates to:
  /// **'Recorded: {amount}'**
  String dayClosingSystem(String amount);

  /// No description provided for @dayClosingCounted.
  ///
  /// In en, this message translates to:
  /// **'Counted'**
  String get dayClosingCounted;

  /// No description provided for @dayClosingCountedHint.
  ///
  /// In en, this message translates to:
  /// **'Leave blank if not counted'**
  String get dayClosingCountedHint;

  /// No description provided for @dayClosingMatch.
  ///
  /// In en, this message translates to:
  /// **'Matches'**
  String get dayClosingMatch;

  /// No description provided for @dayClosingTotalDifference.
  ///
  /// In en, this message translates to:
  /// **'Total difference'**
  String get dayClosingTotalDifference;

  /// No description provided for @dayClosingNote.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get dayClosingNote;

  /// No description provided for @dayClosingAlreadyClosed.
  ///
  /// In en, this message translates to:
  /// **'This day was closed at {time}.'**
  String dayClosingAlreadyClosed(String time);

  /// No description provided for @dayClosingDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete closing'**
  String get dayClosingDelete;

  /// No description provided for @dayClosingDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this closing? You can close the day again afterwards.'**
  String get dayClosingDeleteConfirm;

  /// No description provided for @appointmentEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit appointment'**
  String get appointmentEdit;

  /// No description provided for @appointmentUpdated.
  ///
  /// In en, this message translates to:
  /// **'Appointment updated'**
  String get appointmentUpdated;

  /// No description provided for @appointmentDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get appointmentDate;

  /// No description provided for @inventoryCategoryInk.
  ///
  /// In en, this message translates to:
  /// **'Ink'**
  String get inventoryCategoryInk;

  /// No description provided for @inventoryCategorySupply.
  ///
  /// In en, this message translates to:
  /// **'Supply'**
  String get inventoryCategorySupply;

  /// No description provided for @inventoryFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get inventoryFilterAll;

  /// No description provided for @inventoryFilterLow.
  ///
  /// In en, this message translates to:
  /// **'Low ({count})'**
  String inventoryFilterLow(int count);

  /// No description provided for @inventoryQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get inventoryQuantity;

  /// No description provided for @inventoryMinQuantity.
  ///
  /// In en, this message translates to:
  /// **'Warn at'**
  String get inventoryMinQuantity;

  /// No description provided for @inventoryStock.
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get inventoryStock;

  /// No description provided for @inventoryStockLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get inventoryStockLow;

  /// No description provided for @inventoryStockOut.
  ///
  /// In en, this message translates to:
  /// **'Out'**
  String get inventoryStockOut;

  /// No description provided for @inventoryStockHint.
  ///
  /// In en, this message translates to:
  /// **'Leave blank not to track the quantity'**
  String get inventoryStockHint;

  /// No description provided for @inventoryIncrease.
  ///
  /// In en, this message translates to:
  /// **'Add one'**
  String get inventoryIncrease;

  /// No description provided for @inventoryDecrease.
  ///
  /// In en, this message translates to:
  /// **'Remove one'**
  String get inventoryDecrease;

  /// No description provided for @exportTitle.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get exportTitle;

  /// No description provided for @exportHint.
  ///
  /// In en, this message translates to:
  /// **'The selected month is shared as CSV; Excel and Numbers open it.'**
  String get exportHint;

  /// No description provided for @exportPayments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get exportPayments;

  /// No description provided for @exportExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get exportExpenses;

  /// No description provided for @exportPayouts.
  ///
  /// In en, this message translates to:
  /// **'Payouts'**
  String get exportPayouts;

  /// No description provided for @exportColumnDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get exportColumnDate;

  /// No description provided for @exportColumnCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get exportColumnCustomer;

  /// No description provided for @exportColumnDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get exportColumnDescription;

  /// No description provided for @exportColumnArtist.
  ///
  /// In en, this message translates to:
  /// **'Artist'**
  String get exportColumnArtist;

  /// No description provided for @exportColumnRate.
  ///
  /// In en, this message translates to:
  /// **'Commission %'**
  String get exportColumnRate;

  /// No description provided for @exportFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed: {error}'**
  String exportFailed(String error);

  /// No description provided for @staffSetPay.
  ///
  /// In en, this message translates to:
  /// **'Pay settings'**
  String get staffSetPay;

  /// No description provided for @payTypeCommission.
  ///
  /// In en, this message translates to:
  /// **'Commission'**
  String get payTypeCommission;

  /// No description provided for @payTypeFixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed'**
  String get payTypeFixed;

  /// No description provided for @payTypeFixedPlus.
  ///
  /// In en, this message translates to:
  /// **'Fixed + bonus'**
  String get payTypeFixedPlus;

  /// No description provided for @staffMonthlySalary.
  ///
  /// In en, this message translates to:
  /// **'Monthly fixed'**
  String get staffMonthlySalary;

  /// No description provided for @staffBonusRate.
  ///
  /// In en, this message translates to:
  /// **'Bonus rate (%)'**
  String get staffBonusRate;

  /// No description provided for @staffPayFromThisMonth.
  ///
  /// In en, this message translates to:
  /// **'The fixed amount applies from this month, added in full at the start of each month. Past months do not change.'**
  String get staffPayFromThisMonth;

  /// No description provided for @payLabelCommission.
  ///
  /// In en, this message translates to:
  /// **'{rate}%'**
  String payLabelCommission(String rate);

  /// No description provided for @payLabelFixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed {amount}'**
  String payLabelFixed(String amount);

  /// No description provided for @payLabelFixedPlus.
  ///
  /// In en, this message translates to:
  /// **'Fixed {amount} + {rate}%'**
  String payLabelFixedPlus(String amount, String rate);

  /// No description provided for @payoutsSalaryIncluded.
  ///
  /// In en, this message translates to:
  /// **'Includes {amount} fixed'**
  String payoutsSalaryIncluded(String amount);

  /// No description provided for @staffPayUpdated.
  ///
  /// In en, this message translates to:
  /// **'Pay settings updated.'**
  String get staffPayUpdated;

  /// No description provided for @validationSalaryInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid amount'**
  String get validationSalaryInvalid;

  /// No description provided for @exportColumnSalary.
  ///
  /// In en, this message translates to:
  /// **'Fixed'**
  String get exportColumnSalary;

  /// No description provided for @changeRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Date, duration and price changes were sent to the owner for approval.'**
  String get changeRequestSent;

  /// No description provided for @changeRequestPendingPill.
  ///
  /// In en, this message translates to:
  /// **'Awaiting approval'**
  String get changeRequestPendingPill;

  /// No description provided for @changeRequestsTitle.
  ///
  /// In en, this message translates to:
  /// **'Change requests'**
  String get changeRequestsTitle;

  /// No description provided for @changeRequestApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get changeRequestApprove;

  /// No description provided for @changeRequestReject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get changeRequestReject;

  /// No description provided for @changeRequestBy.
  ///
  /// In en, this message translates to:
  /// **'Requested by {name}'**
  String changeRequestBy(String name);

  /// No description provided for @changeRequestWithdraw.
  ///
  /// In en, this message translates to:
  /// **'Withdraw request'**
  String get changeRequestWithdraw;

  /// No description provided for @changeRequestApproved.
  ///
  /// In en, this message translates to:
  /// **'Change applied.'**
  String get changeRequestApproved;

  /// No description provided for @changeRequestRejected.
  ///
  /// In en, this message translates to:
  /// **'Request rejected.'**
  String get changeRequestRejected;

  /// No description provided for @changeRequestDate.
  ///
  /// In en, this message translates to:
  /// **'Date/time'**
  String get changeRequestDate;

  /// No description provided for @changeRequestDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get changeRequestDuration;

  /// No description provided for @changeRequestPrice.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get changeRequestPrice;

  /// No description provided for @changeRequestNone.
  ///
  /// In en, this message translates to:
  /// **'—'**
  String get changeRequestNone;

  /// No description provided for @staffRequireApproval.
  ///
  /// In en, this message translates to:
  /// **'Time and price changes need approval'**
  String get staffRequireApproval;

  /// No description provided for @staffRequireApprovalHint.
  ///
  /// In en, this message translates to:
  /// **'When on, staff request changes to an appointment\'s date, duration and price; they apply once you approve.'**
  String get staffRequireApprovalHint;

  /// No description provided for @auditTitle.
  ///
  /// In en, this message translates to:
  /// **'Activity log'**
  String get auditTitle;

  /// No description provided for @auditEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing recorded yet.'**
  String get auditEmpty;

  /// No description provided for @auditHint.
  ///
  /// In en, this message translates to:
  /// **'Every addition, change and deletion of payments, expenses, payouts and day closings. This list cannot be edited.'**
  String get auditHint;

  /// No description provided for @auditPayment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get auditPayment;

  /// No description provided for @auditExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get auditExpense;

  /// No description provided for @auditPayout.
  ///
  /// In en, this message translates to:
  /// **'Payout'**
  String get auditPayout;

  /// No description provided for @auditClosing.
  ///
  /// In en, this message translates to:
  /// **'Day closing'**
  String get auditClosing;

  /// No description provided for @auditInserted.
  ///
  /// In en, this message translates to:
  /// **'added'**
  String get auditInserted;

  /// No description provided for @auditUpdated.
  ///
  /// In en, this message translates to:
  /// **'changed'**
  String get auditUpdated;

  /// No description provided for @auditDeleted.
  ///
  /// In en, this message translates to:
  /// **'deleted'**
  String get auditDeleted;

  /// No description provided for @auditSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get auditSystem;

  /// No description provided for @auditUnknownUser.
  ///
  /// In en, this message translates to:
  /// **'Former staff'**
  String get auditUnknownUser;

  /// No description provided for @paymentDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this payment? The deletion shows in the activity log.'**
  String get paymentDeleteConfirm;

  /// No description provided for @paymentDeleted.
  ///
  /// In en, this message translates to:
  /// **'Payment deleted.'**
  String get paymentDeleted;

  /// No description provided for @inventoryCategoryProduct.
  ///
  /// In en, this message translates to:
  /// **'Retail'**
  String get inventoryCategoryProduct;

  /// No description provided for @inventorySalePrice.
  ///
  /// In en, this message translates to:
  /// **'Sale price'**
  String get inventorySalePrice;

  /// No description provided for @productSell.
  ///
  /// In en, this message translates to:
  /// **'Sell product'**
  String get productSell;

  /// No description provided for @productSaleTitle.
  ///
  /// In en, this message translates to:
  /// **'Product sale'**
  String get productSaleTitle;

  /// No description provided for @productSaleProduct.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get productSaleProduct;

  /// No description provided for @productSaleOther.
  ///
  /// In en, this message translates to:
  /// **'Other (type it)'**
  String get productSaleOther;

  /// No description provided for @productSaleName.
  ///
  /// In en, this message translates to:
  /// **'Product name'**
  String get productSaleName;

  /// No description provided for @productSaleUnitPrice.
  ///
  /// In en, this message translates to:
  /// **'Unit price'**
  String get productSaleUnitPrice;

  /// No description provided for @productSaleTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get productSaleTotal;

  /// No description provided for @productSaleSaved.
  ///
  /// In en, this message translates to:
  /// **'Sale recorded.'**
  String get productSaleSaved;

  /// No description provided for @productSaleInStock.
  ///
  /// In en, this message translates to:
  /// **'{count} in stock'**
  String productSaleInStock(int count);

  /// No description provided for @reportsProductSalesIncluded.
  ///
  /// In en, this message translates to:
  /// **'Includes {amount} of product sales'**
  String reportsProductSalesIncluded(String amount);

  /// No description provided for @exportColumnProduct.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get exportColumnProduct;

  /// No description provided for @calendarTimelineView.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get calendarTimelineView;

  /// No description provided for @calendarListView.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get calendarListView;

  /// No description provided for @procedureLabel.
  ///
  /// In en, this message translates to:
  /// **'Procedure'**
  String get procedureLabel;

  /// No description provided for @procedureTattoo.
  ///
  /// In en, this message translates to:
  /// **'Tattoo'**
  String get procedureTattoo;

  /// No description provided for @procedurePiercing.
  ///
  /// In en, this message translates to:
  /// **'Piercing'**
  String get procedurePiercing;

  /// No description provided for @procedureRemoval.
  ///
  /// In en, this message translates to:
  /// **'Tattoo removal'**
  String get procedureRemoval;

  /// No description provided for @piercingPlacement.
  ///
  /// In en, this message translates to:
  /// **'Placement'**
  String get piercingPlacement;

  /// No description provided for @piercingJewelry.
  ///
  /// In en, this message translates to:
  /// **'Jewelry'**
  String get piercingJewelry;

  /// No description provided for @removalSession.
  ///
  /// In en, this message translates to:
  /// **'Session'**
  String get removalSession;

  /// No description provided for @removalTotalSessions.
  ///
  /// In en, this message translates to:
  /// **'Total sessions'**
  String get removalTotalSessions;

  /// No description provided for @removalLaser.
  ///
  /// In en, this message translates to:
  /// **'Laser settings'**
  String get removalLaser;

  /// No description provided for @removalSessionOfTotal.
  ///
  /// In en, this message translates to:
  /// **'Session {session}/{total}'**
  String removalSessionOfTotal(String session, String total);

  /// No description provided for @removalSessionNth.
  ///
  /// In en, this message translates to:
  /// **'Session {session}'**
  String removalSessionNth(String session);

  /// No description provided for @formTemplatePiercing.
  ///
  /// In en, this message translates to:
  /// **'Piercing Consent'**
  String get formTemplatePiercing;

  /// No description provided for @formTemplateRemoval.
  ///
  /// In en, this message translates to:
  /// **'Laser Removal Consent'**
  String get formTemplateRemoval;

  /// No description provided for @formPiercingStatementAllergy.
  ///
  /// In en, this message translates to:
  /// **'I have no known allergy to jewelry materials (nickel etc.).'**
  String get formPiercingStatementAllergy;

  /// No description provided for @formPiercingStatementHealing.
  ///
  /// In en, this message translates to:
  /// **'I understand healing can take months and that I must follow the aftercare instructions.'**
  String get formPiercingStatementHealing;

  /// No description provided for @formPiercingStatementNotPregnant.
  ///
  /// In en, this message translates to:
  /// **'I am not pregnant or breastfeeding.'**
  String get formPiercingStatementNotPregnant;

  /// No description provided for @formRemovalStatementSessions.
  ///
  /// In en, this message translates to:
  /// **'I understand full removal takes several sessions and the result is not guaranteed.'**
  String get formRemovalStatementSessions;

  /// No description provided for @formRemovalStatementSun.
  ///
  /// In en, this message translates to:
  /// **'I have not exposed the area to sun or tanning products in the last 4 weeks.'**
  String get formRemovalStatementSun;

  /// No description provided for @formRemovalStatementRisks.
  ///
  /// In en, this message translates to:
  /// **'I understand blistering, scabbing, colour change and scarring can occur.'**
  String get formRemovalStatementRisks;

  /// No description provided for @locationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Locations'**
  String get locationsTitle;

  /// No description provided for @locationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add them if you have more than one'**
  String get locationsSubtitle;

  /// No description provided for @locationsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No locations yet. A single-location studio doesn\'t need them; once you add a second, appointments and finances split by location.'**
  String get locationsEmpty;

  /// No description provided for @locationAdd.
  ///
  /// In en, this message translates to:
  /// **'Add location'**
  String get locationAdd;

  /// No description provided for @locationEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit location'**
  String get locationEdit;

  /// No description provided for @locationName.
  ///
  /// In en, this message translates to:
  /// **'Location name'**
  String get locationName;

  /// No description provided for @locationAddress.
  ///
  /// In en, this message translates to:
  /// **'Address (optional)'**
  String get locationAddress;

  /// No description provided for @locationNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Location name is required'**
  String get locationNameRequired;

  /// No description provided for @locationDeactivate.
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get locationDeactivate;

  /// No description provided for @locationActivate.
  ///
  /// In en, this message translates to:
  /// **'Activate'**
  String get locationActivate;

  /// No description provided for @locationInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get locationInactive;

  /// No description provided for @locationLabel.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get locationLabel;

  /// No description provided for @locationAll.
  ///
  /// In en, this message translates to:
  /// **'All locations'**
  String get locationAll;

  /// No description provided for @locationNone.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get locationNone;

  /// No description provided for @expenseLocationShared.
  ///
  /// In en, this message translates to:
  /// **'Shared (all locations)'**
  String get expenseLocationShared;

  /// No description provided for @expensesSharedExcluded.
  ///
  /// In en, this message translates to:
  /// **'Shared expenses not included'**
  String get expensesSharedExcluded;

  /// No description provided for @reportsNetBranchBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Location expenses {expenses} · shared expenses and payouts not included'**
  String reportsNetBranchBreakdown(Object expenses);

  /// No description provided for @dayClosingBranchesClosed.
  ///
  /// In en, this message translates to:
  /// **'{closed} of {total} locations closed today'**
  String dayClosingBranchesClosed(int closed, int total);

  /// No description provided for @dayClosingUnassigned.
  ///
  /// In en, this message translates to:
  /// **'{amount} taken today has no location and is not in any location\'s count.'**
  String dayClosingUnassigned(Object amount);

  /// No description provided for @staffHomeLocation.
  ///
  /// In en, this message translates to:
  /// **'Home location'**
  String get staffHomeLocation;

  /// No description provided for @payoutsAtLocation.
  ///
  /// In en, this message translates to:
  /// **'At this location: collected {collected} · share {earned}'**
  String payoutsAtLocation(Object collected, Object earned);

  /// No description provided for @expenseLocationSharedShort.
  ///
  /// In en, this message translates to:
  /// **'Shared'**
  String get expenseLocationSharedShort;

  /// No description provided for @serviceSupplies.
  ///
  /// In en, this message translates to:
  /// **'Supplies used'**
  String get serviceSupplies;

  /// No description provided for @serviceSuppliesHint.
  ///
  /// In en, this message translates to:
  /// **'Deducted from stock when an appointment with this service is completed.'**
  String get serviceSuppliesHint;

  /// No description provided for @serviceSupplyAdd.
  ///
  /// In en, this message translates to:
  /// **'Add supply'**
  String get serviceSupplyAdd;

  /// No description provided for @serviceSuppliesNone.
  ///
  /// In en, this message translates to:
  /// **'No supplies with a tracked count in inventory yet.'**
  String get serviceSuppliesNone;

  /// No description provided for @serviceSuppliesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 supply} other{{count} supplies}}'**
  String serviceSuppliesCount(int count);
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
