import 'package:flutter/foundation.dart';

import 'api.dart';
import 'models.dart';

const kCities = ['Pune', 'Mumbai', 'Bengaluru', 'Chennai'];

/// App-wide state: signed-in user and the shopping cart.
class AppStore extends ChangeNotifier {
  final Api api = Api();
  bool ready = false;
  Map<String, dynamic>? user;

  int? cartRestaurantId;
  String cartRestaurantName = '';
  final Map<int, MenuItem> _items = {};
  final Map<int, int> _qty = {};

  String get city => (user?['city'] as String?) ?? 'Pune';
  int get wallet => (user?['wallet'] as num?)?.toInt() ?? 0;
  int get points => (user?['points'] as num?)?.toInt() ?? 0;
  String get userName => (user?['name'] as String?) ?? '';

  Future<void> init() async {
    await api.init();
    api.onUnauthorized = () => signOut();
    if (api.token != null) {
      try {
        user = Map<String, dynamic>.from(await api.get('/me') as Map);
      } catch (_) {
        user = null;
      }
    }
    ready = true;
    notifyListeners();
  }

  Future<void> _auth(String path, Map<String, dynamic> body) async {
    final res = await api.post(path, body) as Map;
    await api.setToken(res['token'] as String);
    user = Map<String, dynamic>.from(res['user'] as Map);
    notifyListeners();
  }

  Future<void> signIn(String email, String password) =>
      _auth('/auth/login', {'email': email.trim(), 'password': password});

  Future<void> signInDemo() => _auth('/auth/login', {'email': 'demo@timelybite.app', 'password': 'demo123'});

  Future<void> register(String name, String email, String password, String city) =>
      _auth('/auth/register', {'name': name.trim(), 'email': email.trim(), 'password': password, 'city': city});

  Future<void> signOut() async {
    await api.setToken(null);
    await api.clearCache();
    user = null;
    clearCart();
  }

  Future<void> refreshUser() async {
    try {
      user = Map<String, dynamic>.from(await api.get('/me', cache: false) as Map);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> updateProfile({String? city, String? address, String? name}) async {
    final oldCity = this.city;
    final body = <String, dynamic>{};
    if (city != null) body['city'] = city;
    if (address != null) body['address'] = address;
    if (name != null) body['name'] = name;
    user = Map<String, dynamic>.from(await api.put('/me', body) as Map);
    if (city != null && city != oldCity) clearCart();
    notifyListeners();
  }

  // ------------------------------------------------------------ cart
  int qtyOf(int itemId) => _qty[itemId] ?? 0;
  int get cartCount => _qty.values.fold(0, (a, b) => a + b);

  int get cartSubtotal {
    var total = 0;
    _qty.forEach((id, q) => total += _items[id]!.price * q);
    return total;
  }

  List<MapEntry<MenuItem, int>> get cartLines =>
      _qty.entries.map((e) => MapEntry(_items[e.key]!, e.value)).toList();

  void add(MenuItem item, String restaurantName) {
    if (cartRestaurantId != item.restaurantId) {
      _items.clear();
      _qty.clear();
      cartRestaurantId = item.restaurantId;
      cartRestaurantName = restaurantName;
    }
    _items[item.id] = item;
    _qty[item.id] = qtyOf(item.id) + 1;
    notifyListeners();
  }

  void remove(MenuItem item) {
    final q = qtyOf(item.id);
    if (q <= 1) {
      _qty.remove(item.id);
      _items.remove(item.id);
      if (_qty.isEmpty) cartRestaurantId = null;
    } else {
      _qty[item.id] = q - 1;
    }
    notifyListeners();
  }

  void clearCart() {
    _items.clear();
    _qty.clear();
    cartRestaurantId = null;
    cartRestaurantName = '';
    notifyListeners();
  }
}

final AppStore store = AppStore();
