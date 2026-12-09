import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import 'view_state.dart';

/// Provider data mahasiswa dari REST API Reqres (P02 & P03).
/// Dulu bernama DataProvider; diganti ApiProvider sesuai istilah soal UAS.
class ApiProvider extends ChangeNotifier {
  /// ApiService bisa diganti versi palsu saat unit test (pola Materi P09).
  ApiProvider({ApiService? apiService}) : _apiService = apiService ?? ApiService();

  final ApiService _apiService;

  ViewState _state = ViewState.initial;
  List<UserModel> _users = [];
  String _errorMessage = '';

  ViewState get state => _state;
  List<UserModel> get users => _users;
  String get errorMessage => _errorMessage;

  /// Memuat daftar mahasiswa memakai Future dan pola ViewState.
  Future<void> loadUsers({String? token}) async {
    _state = ViewState.loading;
    _errorMessage = '';
    notifyListeners();

    try {
      final result = await _apiService.fetchUsers(token: token);
      _users = result;
      _state = result.isEmpty ? ViewState.empty : ViewState.loaded;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _state = ViewState.error;
    }
    notifyListeners();
  }

  /// Memuat ulang data API (tarik untuk menyegarkan)
  Future<void> refreshUsers() => loadUsers();
}
