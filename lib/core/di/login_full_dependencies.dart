import 'package:ufood_admin/core/auth/auth_session.dart';
import 'package:ufood_admin/core/auth/saved_session.dart';
import 'package:ufood_admin/core/network/api_client.dart';
import 'package:ufood_admin/features/login/data/auth_service.dart';
import 'package:ufood_admin/features/login/view/login_controller.dart';

class LoginFullDependencies {
  late final AuthService authService;
  late final LoginController login;

  LoginFullDependencies(
    ApiClient api,
    AuthSession session,
    SavedSession savedSession,
  ) {
    authService = AuthService(api);
    login = LoginController(authService, session, savedSession);
  }
}
