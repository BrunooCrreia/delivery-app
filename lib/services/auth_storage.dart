import 'package:shared_preferences/shared_preferences.dart';

class AuthStorage {
  AuthStorage({SharedPreferences? preferences}) : _preferences = preferences;

  SharedPreferences? _preferences;

  static const String _tokenKey = 'auth_token';
  static const String _userNameKey = 'user_name';
  static const String _userPhotoKey = 'user_photo';
  static const String _userIdKey = 'user_id';
  static const String _userTipoKey = 'user_tipo';
  static const String _userEmailKey = 'user_email';
  static const String _aprovadoKey = 'restaurante_aprovado';

  Future<SharedPreferences> _getPrefs() async {
    _preferences ??= await SharedPreferences.getInstance();
    return _preferences!;
  }

  Future<void> saveToken(String token) async {
    final prefs = await _getPrefs();
    await prefs.setString(_tokenKey, token);
  }

  Future<String?> getToken() async {
    final prefs = await _getPrefs();
    final token = prefs.getString(_tokenKey);
    return token != null && token.isNotEmpty ? token : null;
  }

  Future<bool> hasToken() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  Future<bool> isTokenValid() async {
    final token = await getToken();
    if (token == null || token.isEmpty) return false;
    final parts = token.split('.');
    return parts.length >= 2;
  }

  Future<void> saveUserData({required String nome, String? photoUrl}) async {
    final prefs = await _getPrefs();
    await prefs.setString(_userNameKey, nome);
    if (photoUrl != null && photoUrl.isNotEmpty) {
      await prefs.setString(_userPhotoKey, photoUrl);
    }
  }

  Future<String?> getUserName() async {
    final prefs = await _getPrefs();
    return prefs.getString(_userNameKey);
  }

  Future<String?> getUserPhoto() async {
    final prefs = await _getPrefs();
    return prefs.getString(_userPhotoKey);
  }

  Future<void> saveUserId(int id) async {
    final prefs = await _getPrefs();
    await prefs.setInt(_userIdKey, id);
  }

  Future<int?> getUserId() async {
    final prefs = await _getPrefs();
    return prefs.getInt(_userIdKey);
  }

  /// Salva o tipo de conta ("MOTOBOY" ou "RESTAURANTE") vindo do login/registro,
  /// usado pra decidir o que mostrar na aba Vagas da HomeScreen.
  Future<void> saveUserTipo(String tipo) async {
    final prefs = await _getPrefs();
    await prefs.setString(_userTipoKey, tipo);
  }

  Future<String?> getUserTipo() async {
    final prefs = await _getPrefs();
    return prefs.getString(_userTipoKey);
  }

  Future<bool> isRestaurante() async {
    final tipo = await getUserTipo();
    return tipo?.toUpperCase() == 'RESTAURANTE';
  }

  Future<void> saveUserEmail(String email) async {
    final prefs = await _getPrefs();
    await prefs.setString(_userEmailKey, email);
  }

  Future<String?> getUserEmail() async {
    final prefs = await _getPrefs();
    return prefs.getString(_userEmailKey);
  }

  /// Só se aplica a restaurantes: `false` quando o cadastro ainda aguarda
  /// aprovação (o backend bloqueia a criação de vagas nesse caso). `null`
  /// quando a API não informou.
  Future<void> saveRestauranteAprovado(bool? aprovado) async {
    final prefs = await _getPrefs();
    if (aprovado == null) {
      await prefs.remove(_aprovadoKey);
    } else {
      await prefs.setBool(_aprovadoKey, aprovado);
    }
  }

  Future<bool?> getRestauranteAprovado() async {
    final prefs = await _getPrefs();
    return prefs.getBool(_aprovadoKey);
  }

  /// Salva os dados de sessão devolvidos por /auth/login e /auth/register
  /// (LoginResponse). Centralizado aqui pra login e os dois cadastros
  /// gravarem exatamente as mesmas chaves.
  Future<void> saveSession({
    required String token,
    Map<String, dynamic>? user,
    String? tipoPadrao,
  }) async {
    await saveToken(token);
    final u = (user?['user'] is Map<String, dynamic>)
        ? user!['user'] as Map<String, dynamic>
        : user;
    final nome = u?['nome'] as String?;
    if (nome != null && nome.isNotEmpty) {
      await saveUserData(
        nome: nome,
        photoUrl: u?['selfieDocumento'] as String?,
      );
    }
    final id = u?['id'];
    if (id is int) await saveUserId(id);
    final email = u?['email'] as String?;
    if (email != null && email.isNotEmpty) await saveUserEmail(email);
    final tipo = (u?['tipo'] as String?) ?? tipoPadrao;
    if (tipo != null && tipo.isNotEmpty) await saveUserTipo(tipo);
    final aprovado = u?['aprovado'];
    await saveRestauranteAprovado(aprovado is bool ? aprovado : null);
  }

  Future<void> logout() async {
    final prefs = await _getPrefs();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userNameKey);
    await prefs.remove(_userPhotoKey);
    await prefs.remove(_userIdKey);
    await prefs.remove(_userTipoKey);
    await prefs.remove(_userEmailKey);
    await prefs.remove(_aprovadoKey);
  }
}
