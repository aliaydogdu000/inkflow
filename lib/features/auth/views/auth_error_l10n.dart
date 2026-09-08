import 'package:inkflow/features/auth/bloc/auth_state.dart';
import 'package:inkflow/l10n/app_localizations.dart';

/// Maps [AuthErrorCode] to a localized error message.
extension AuthErrorCodeL10n on AuthErrorCode {
  String localize(AppLocalizations l10n) {
    switch (this) {
      case AuthErrorCode.signInFailed:
        return l10n.errorSignInFailed;
      case AuthErrorCode.signUpFailed:
        return l10n.errorSignUpFailed;
      case AuthErrorCode.signOutFailed:
        return l10n.errorSignOutFailed;
      case AuthErrorCode.invalidCredentials:
        return l10n.errorInvalidCredentials;
      case AuthErrorCode.emailNotConfirmed:
        return l10n.errorEmailNotConfirmed;
      case AuthErrorCode.userAlreadyRegistered:
        return l10n.errorUserAlreadyRegistered;
      case AuthErrorCode.passwordTooShort:
        return l10n.errorPasswordTooShort;
      case AuthErrorCode.resetRequestFailed:
        return l10n.errorResetRequestFailed;
      case AuthErrorCode.resetCodeInvalid:
        return l10n.errorResetCodeInvalid;
      case AuthErrorCode.resetFailed:
        return l10n.errorResetFailed;
      case AuthErrorCode.samePassword:
        return l10n.errorSamePassword;
      case AuthErrorCode.unexpected:
        return l10n.errorUnexpected;
    }
  }
}
