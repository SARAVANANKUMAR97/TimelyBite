class Restaurant {
  final int id;
  final String name, cuisine, city, area, emoji, imageUrl;
  final double rating;
  final int etaMin, priceForTwo;
  final bool dining;

  Restaurant.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        name = j['name'] as String,
        cuisine = j['cuisine'] as String,
        city = j['city'] as String,
        area = (j['area'] ?? '') as String,
        emoji = (j['emoji'] ?? '🍽️') as String,
        imageUrl = (j['image_url'] ?? '') as String,
        rating = (j['rating'] as num).toDouble(),
        etaMin = (j['eta_min'] as num).toInt(),
        priceForTwo = (j['price_for_two'] as num).toInt(),
        dining = j['dining'] as bool;
}

class MenuItem {
  final int id, restaurantId, price, calories, protein;
  final String name, description, category, emoji, imageUrl;
  final bool veg, healthy;
  final String? restaurantName;

  MenuItem.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        restaurantId = j['restaurant_id'] as int,
        price = (j['price'] as num).toInt(),
        calories = (j['calories'] as num).toInt(),
        protein = (j['protein'] as num).toInt(),
        name = j['name'] as String,
        description = (j['description'] ?? '') as String,
        category = (j['category'] ?? 'Menu') as String,
        emoji = (j['emoji'] ?? '🍽️') as String,
        imageUrl = (j['image_url'] ?? '') as String,
        veg = j['veg'] as bool,
        healthy = j['healthy'] as bool,
        restaurantName = j['restaurant_name'] as String?;
}

List<Map<String, dynamic>> asMaps(dynamic list) =>
    (list as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
