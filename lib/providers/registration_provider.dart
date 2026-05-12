import 'package:flutter/material.dart';
import '../core/app_config.dart';
import '../data/repositories/firestore_repository.dart';
import '../models/registered_volunteer.dart';
import 'user_provider.dart';

class RegistrationProvider extends ChangeNotifier {
  final FirestoreRepository? _repo;
  final UserProvider _userProvider;

  bool _isLoading = false;
  String? _error;
  List<RegisteredVolunteer> _registrants = [];

  RegistrationProvider({
    required UserProvider userProvider,
    FirestoreRepository? repo,
  })  : _userProvider = userProvider,
        _repo = repo;

  bool get isLoading => _isLoading;
  String? get error => _error;
  List<RegisteredVolunteer> get registrants =>
      List.unmodifiable(_registrants);

  Future<void> loadForOpportunity(String opportunityId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      if (kUseFirebase && _repo != null) {
        _registrants =
            await _repo.fetchOpportunityRegistrations(opportunityId);
        if (_registrants.isEmpty && _userProvider.isRegistered(opportunityId)) {
          _registrants = [
            RegisteredVolunteer(
              uid: 'local',
              name: _userProvider.name.isEmpty
                  ? 'Volunteer'
                  : _userProvider.name,
              email: _userProvider.email,
              tags: _userProvider.compassTags,
            ),
          ];
        }
      } else {
        _registrants = _userProvider.isRegistered(opportunityId)
            ? [
                RegisteredVolunteer(
                  uid: 'local',
                  name: _userProvider.name.isEmpty
                      ? 'Volunteer'
                      : _userProvider.name,
                  email: _userProvider.email,
                  tags: _userProvider.compassTags,
                ),
              ]
            : [];
      }
    } catch (e) {
      _error = 'Unable to load registrations.';
      _registrants = [];
    }

    _isLoading = false;
    notifyListeners();
  }
}
