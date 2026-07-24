import '../models/user_profile_model.dart';

class UserSession {
  UserSession._();

  static final UserSession instance = UserSession._();

  UserProfileModel? profile;

  void clear() {
    profile = null;
  }
}