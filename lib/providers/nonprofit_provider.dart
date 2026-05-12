import 'package:flutter/material.dart';
import '../models/nonprofit_org.dart';
import '../services/nonprofit_service.dart';

enum NonprofitStatus { idle, loading, loaded, error }

class NonprofitProvider extends ChangeNotifier {
  final _service = NonprofitService();

  List<NonprofitOrg> _orgs = [];
  NonprofitStatus _status = NonprofitStatus.idle;
  String _lastQuery = '';

  List<NonprofitOrg> get orgs => List.unmodifiable(_orgs);
  NonprofitStatus get status => _status;
  bool get isLoading => _status == NonprofitStatus.loading;

  Future<void> fetchDefault() async {
    if (_status != NonprofitStatus.idle) return;
    await _load('volunteer community service');
  }

  Future<void> search(String query) async {
    final q = query.trim().isEmpty ? 'volunteer' : query.trim();
    if (q == _lastQuery && _status == NonprofitStatus.loaded) return;
    await _load(q);
  }

  Future<void> _load(String query) async {
    _status = NonprofitStatus.loading;
    notifyListeners();
    try {
      _orgs = await _service.search(query);
      _lastQuery = query;
      _status = NonprofitStatus.loaded;
    } catch (_) {
      _status = NonprofitStatus.error;
    }
    notifyListeners();
  }

  void reset() {
    _status = NonprofitStatus.idle;
    _orgs = [];
    _lastQuery = '';
    notifyListeners();
    fetchDefault();
  }

  final List<NonprofitOrg> _localOrgs = [];
  List<NonprofitOrg> get localOrgs => List.unmodifiable(_localOrgs);

  void addOrg(NonprofitOrg org) {
    _localOrgs.add(org);
    notifyListeners();
  }
}
