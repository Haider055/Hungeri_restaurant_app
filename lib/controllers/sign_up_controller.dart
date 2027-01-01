import 'package:get/get.dart';

import '../models/registration_model.dart';
import '../services/account_service.dart';
import '../services/storage_service.dart';
import 'load_controller.dart';

/// What the sign-up screen needs before it can show a form.
typedef SignUpSetup = ({bool needsSms, List<(String, String)> types});

class SignUpController extends LoadController<SignUpSetup> {
  final _service = AccountService.instance;

  /// Set once sent: the screen turns into the application's status.
  final Rxn<RegistrationModel> sent = Rxn<RegistrationModel>();

  @override
  Future<SignUpSetup> fetchData() async {
    final saved = StorageService.instance.registrationId;
    if (saved != null) sent.value = await _service.registration(saved);
    final (needsSms, types) =
        await (_service.signUpNeedsSms(), _service.businessTypes()).wait;
    return (needsSms: needsSms, types: types);
  }

  Future<void> apply(Map<String, dynamic> body) => save(() async {
        final r = await _service.register(body);
        await StorageService.instance.setRegistrationId(r.id);
        sent.value = r;
      }, failure: 'Could not send');

  /// Forget the one on this phone, to send another.
  Future<void> startAgain() async {
    await StorageService.instance.setRegistrationId(null);
    sent.value = null;
  }
}

class ForgotPasswordController extends ApiController {
  final _service = AccountService.instance;

  /// The address a code went to.
  final RxnString sentTo = RxnString();

  Future<void> sendCode(String email) => save(() async {
        await _service.sendResetCode(email);
        sentTo.value = email;
      }, failure: 'Could not send the code');

  Future<void> reset(String code, String password) => save(
      () => _service.resetPassword(
          email: sentTo.value!, code: code, password: password),
      success: 'Password changed. Sign in with the new one.',
      failure: 'Could not change the password',
      close: true);
}
