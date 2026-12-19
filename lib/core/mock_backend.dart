import 'dart:math';

import 'api.dart';

/// Full in-memory static backend mirroring `backend/app/main.py` and `logic.py`.
/// Used automatically when the FastAPI server is offline or when Static Mode is enabled,
/// so every feature (auth, restaurants, menus, cart, quotes, orders, tracking,
/// dining, healthy mode, arcade, gift vouchers, wallet, support) works out of the box.
class MockBackend {
  static final MockBackend instance = MockBackend._();
  MockBackend._() {
    _seed();
  }

  int _nextOrderId = 1042;
  int _nextResId = 201;
  int _nextVoucherId = 301;
  int _nextTicketId = 401;
  int _nextTxnId = 501;

  Map<String, dynamic> _user = {
    'id': 1,
    'name': 'Aarav Sharma',
    'email': 'demo@timelybite.app',
    'city': 'Pune',
    'address': 'Flat 402, Clover Residency, Koregaon Park, Pune',
    'wallet': 650,
    'points': 250,
  };

  final List<Map<String, dynamic>> _restaurants = [];
  final List<Map<String, dynamic>> _menuItems = [];
  final List<Map<String, dynamic>> _orders = [];
  final List<Map<String, dynamic>> _txns = [];
  final List<Map<String, dynamic>> _reservations = [];
  final List<Map<String, dynamic>> _vouchers = [];
  final List<Map<String, dynamic>> _tickets = [];
  final List<Map<String, dynamic>> _leaderboard = [
    {'name': 'Diya K.', 'best': 190},
    {'name': 'Rohan M.', 'best': 160},
    {'name': 'Ananya S.', 'best': 140},
    {'name': 'Kabir V.', 'best': 110},
  ];
  int _myBestScore = 120;
  int _todayArcadeReward = 0;

  void _seed() {
    final specs = [
      {
        'id': 1,
        'name': 'The Urban Kitchen',
        'cuisine': 'North Indian, Continental',
        'city': 'Pune',
        'area': 'Koregaon Park',
        'rating': 4.6,
        'eta_min': 28,
        'emoji': '🍛',
        'image_url': 'https://images.unsplash.com/photo-1585937421612-70a008356fbe?auto=format&fit=crop&w=900&q=80',
        'dining': true,
        'price_for_two': 900,
        'items': [
          (101, 'Paneer Tikka Bowl', 'Smoky paneer, grains and mint dressing', 189, 'Bowls', true, 420, 24, true, '🥗',
              'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?auto=format&fit=crop&w=600&q=80'),
          (102, 'Butter Chicken', 'Creamy tomato gravy with tender chicken', 289, 'Mains', false, 620, 32, false, '🍛',
              'https://images.unsplash.com/photo-1603894584373-5ac82b2ae398?auto=format&fit=crop&w=600&q=80'),
          (103, 'Dal Makhani', 'Slow cooked black lentils', 199, 'Mains', true, 480, 16, false, '🍲',
              'https://images.unsplash.com/photo-1546833999-b9f581a1996d?auto=format&fit=crop&w=600&q=80'),
          (104, 'Grilled Chicken Salad', 'Greens, grilled chicken and lemon dressing', 229, 'Salads', false, 310, 34, true, '🥗',
              'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?auto=format&fit=crop&w=600&q=80'),
          (105, 'Garlic Naan', 'Fresh tandoor naan', 49, 'Breads', true, 260, 7, false, '🫓',
              'https://images.unsplash.com/photo-1601050690597-df0568f70950?auto=format&fit=crop&w=600&q=80'),
          (106, 'Gulab Jamun', 'Two warm pieces', 79, 'Desserts', true, 300, 4, false, '🍮',
              'https://images.unsplash.com/photo-1666190092159-3171cf0fbb12?auto=format&fit=crop&w=600&q=80'),
        ],
      },
      {
        'id': 2,
        'name': 'Bun & Beyond',
        'cuisine': 'Burgers, Fast Food',
        'city': 'Pune',
        'area': 'Viman Nagar',
        'rating': 4.5,
        'eta_min': 22,
        'emoji': '🍔',
        'image_url': 'https://images.unsplash.com/photo-1550547660-d9450f859349?auto=format&fit=crop&w=900&q=80',
        'dining': false,
        'price_for_two': 450,
        'items': [
          (201, 'Classic Cheese Burger', 'Grilled patty, cheese and house sauce', 199, 'Burgers', false, 640, 28, false, '🍔',
              'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?auto=format&fit=crop&w=600&q=80'),
          (202, 'Veggie Crunch Burger', 'Crispy veg patty with slaw', 159, 'Burgers', true, 520, 14, false, '🍔',
              'https://images.unsplash.com/photo-1520072959219-c595dc870360?auto=format&fit=crop&w=600&q=80'),
          (203, 'Peri Peri Fries', 'Crisp fries with peri peri dust', 99, 'Sides', true, 380, 5, false, '🍟',
              'https://images.unsplash.com/photo-1573080496219-bb080dd4f877?auto=format&fit=crop&w=600&q=80'),
          (204, 'Grilled Chicken Wrap', 'Whole wheat wrap, light sauce', 169, 'Wraps', false, 390, 29, true, '🌯',
              'https://images.unsplash.com/photo-1626700051175-6818013e1d4f?auto=format&fit=crop&w=600&q=80'),
          (205, 'Cold Coffee', 'Thick and chilled', 109, 'Drinks', true, 220, 6, false, '🥤',
              'https://images.unsplash.com/photo-1461023058943-07fcbe16d735?auto=format&fit=crop&w=600&q=80'),
        ],
      },
      {
        'id': 3,
        'name': 'Green Bowl Co.',
        'cuisine': 'Healthy, Salads, Bowls',
        'city': 'Pune',
        'area': 'Baner',
        'rating': 4.4,
        'eta_min': 25,
        'emoji': '🥗',
        'image_url': 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?auto=format&fit=crop&w=900&q=80',
        'dining': true,
        'price_for_two': 650,
        'items': [
          (301, 'Quinoa Power Bowl', 'Quinoa, chickpeas, avocado, tahini', 249, 'Bowls', true, 410, 18, true, '🥗',
              'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?auto=format&fit=crop&w=600&q=80'),
          (302, 'Tofu Teriyaki Bowl', 'Seared tofu, brown rice, greens', 239, 'Bowls', true, 440, 22, true, '🍚',
              'https://images.unsplash.com/photo-1540420773420-3366772f4999?auto=format&fit=crop&w=600&q=80'),
          (303, 'Egg White Omelette', 'Spinach, mushroom, herbs', 149, 'Breakfast', false, 190, 20, true, '🍳',
              'https://images.unsplash.com/photo-1510693206972-df098062cb71?auto=format&fit=crop&w=600&q=80'),
          (304, 'Berry Protein Smoothie', 'Berries, yoghurt, whey', 169, 'Drinks', true, 230, 25, true, '🥤',
              'https://images.unsplash.com/photo-1553530666-ba11a7da3888?auto=format&fit=crop&w=600&q=80'),
          (305, 'Sprout Chaat', 'Sprouts, lemon, tomato', 99, 'Snacks', true, 160, 10, true, '🥗',
              'https://images.unsplash.com/photo-1505253716362-afaea1d3d1af?auto=format&fit=crop&w=600&q=80'),
        ],
      },
      {
        'id': 4,
        'name': 'Noodle Lane',
        'cuisine': 'Chinese, Noodles',
        'city': 'Pune',
        'area': 'Camp',
        'rating': 4.3,
        'eta_min': 30,
        'emoji': '🍜',
        'image_url': 'https://images.unsplash.com/photo-1569718212165-3a8278d5f624?auto=format&fit=crop&w=900&q=80',
        'dining': false,
        'price_for_two': 500,
        'items': [
          (401, 'Veg Hakka Noodles', 'Wok tossed with crunchy veg', 149, 'Noodles', true, 520, 12, false, '🍜',
              'https://images.unsplash.com/photo-1585032226651-759b368d7246?auto=format&fit=crop&w=600&q=80'),
          (402, 'Chicken Schezwan Noodles', 'Spicy and smoky', 189, 'Noodles', false, 600, 26, false, '🍜',
              'https://images.unsplash.com/photo-1555126634-323283e090fa?auto=format&fit=crop&w=600&q=80'),
          (403, 'Veg Manchow Soup', 'Hot and crunchy', 99, 'Soups', true, 150, 4, true, '🍲',
              'https://images.unsplash.com/photo-1547592166-23ac45744acd?auto=format&fit=crop&w=600&q=80'),
          (404, 'Chilli Paneer', 'Dry, with peppers', 189, 'Starters', true, 470, 20, false, '🍢',
              'https://images.unsplash.com/photo-1567188040759-fb8a883dc6d8?auto=format&fit=crop&w=600&q=80'),
        ],
      },
      {
        'id': 5,
        'name': 'Marine Drive Tiffin',
        'cuisine': 'Indian, Street Food',
        'city': 'Mumbai',
        'area': 'Churchgate',
        'rating': 4.5,
        'eta_min': 27,
        'emoji': '🥘',
        'image_url': 'https://images.unsplash.com/photo-1606491956689-2ea866880c84?auto=format&fit=crop&w=900&q=80',
        'dining': true,
        'price_for_two': 600,
        'items': [
          (501, 'Vada Pav', 'Mumbai classic', 40, 'Snacks', true, 290, 6, false, '🥪',
              'https://images.unsplash.com/photo-1606491956689-2ea866880c84?auto=format&fit=crop&w=600&q=80'),
          (502, 'Pav Bhaji', 'Buttery bhaji with soft pav', 149, 'Mains', true, 560, 12, false, '🍛',
              'https://images.unsplash.com/photo-1606491956689-2ea866880c84?auto=format&fit=crop&w=600&q=80'),
          (503, 'Grilled Fish Thali', 'Fish, rice, dal, salad', 329, 'Thali', false, 540, 36, true, '🐟',
              'https://images.unsplash.com/photo-1580476262798-bddd9f4b7369?auto=format&fit=crop&w=600&q=80'),
          (504, 'Masala Chai', 'Kulhad chai', 30, 'Drinks', true, 90, 2, false, '🍵',
              'https://images.unsplash.com/photo-1561336313-0bd5e0b27ec8?auto=format&fit=crop&w=600&q=80'),
        ],
      },
      {
        'id': 6,
        'name': 'Bombay Pizzeria',
        'cuisine': 'Pizza, Italian',
        'city': 'Mumbai',
        'area': 'Bandra',
        'rating': 4.4,
        'eta_min': 32,
        'emoji': '🍕',
        'image_url': 'https://images.unsplash.com/photo-1513104890138-7c749659a591?auto=format&fit=crop&w=900&q=80',
        'dining': true,
        'price_for_two': 1000,
        'items': [
          (601, 'Margherita', 'Tomato, mozzarella, basil', 299, 'Pizza', true, 720, 28, false, '🍕',
              'https://images.unsplash.com/photo-1574071318508-1cdbab80d002?auto=format&fit=crop&w=600&q=80'),
          (602, 'Farmhouse Pizza', 'Mushroom, capsicum, olives', 349, 'Pizza', true, 780, 30, false, '🍕',
              'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?auto=format&fit=crop&w=600&q=80'),
          (603, 'Caesar Salad', 'Romaine, parmesan, light dressing', 229, 'Salads', true, 280, 12, true, '🥗',
              'https://images.unsplash.com/photo-1550304943-4f24f54ddde9?auto=format&fit=crop&w=600&q=80'),
          (604, 'Tiramisu', 'Classic Italian dessert', 189, 'Desserts', true, 410, 6, false, '🍰',
              'https://images.unsplash.com/photo-1571877227200-a0d98ea607e9?auto=format&fit=crop&w=600&q=80'),
        ],
      },
      {
        'id': 7,
        'name': 'Filter Coffee House',
        'cuisine': 'South Indian, Breakfast',
        'city': 'Bengaluru',
        'area': 'Indiranagar',
        'rating': 4.7,
        'eta_min': 24,
        'emoji': '☕',
        'image_url': 'https://images.unsplash.com/photo-1630383249896-424e482df921?auto=format&fit=crop&w=900&q=80',
        'dining': true,
        'price_for_two': 400,
        'items': [
          (701, 'Masala Dosa', 'Crispy dosa, potato masala, chutneys', 119, 'Breakfast', true, 380, 8, false, '🥞',
              'https://images.unsplash.com/photo-1630383249896-424e482df921?auto=format&fit=crop&w=600&q=80'),
          (702, 'Idli Sambar', 'Three idlis with sambar', 89, 'Breakfast', true, 250, 9, true, '🍚',
              'https://images.unsplash.com/photo-1589301760014-d929f3979dbc?auto=format&fit=crop&w=600&q=80'),
          (703, 'Ragi Dosa', 'Millet dosa with chutney', 129, 'Breakfast', true, 270, 8, true, '🥞',
              'https://images.unsplash.com/photo-1668236543090-82eba5ee5976?auto=format&fit=crop&w=600&q=80'),
          (704, 'Filter Coffee', 'Strong and frothy', 49, 'Drinks', true, 80, 2, false, '☕',
              'https://images.unsplash.com/photo-1509042239860-f550ce710b93?auto=format&fit=crop&w=600&q=80'),
        ],
      },
      {
        'id': 8,
        'name': 'Dum Biryani House',
        'cuisine': 'Biryani, Mughlai',
        'city': 'Bengaluru',
        'area': 'Koramangala',
        'rating': 4.5,
        'eta_min': 35,
        'emoji': '🍚',
        'image_url': 'https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?auto=format&fit=crop&w=900&q=80',
        'dining': false,
        'price_for_two': 700,
        'items': [
          (801, 'Chicken Dum Biryani', 'Slow cooked basmati and chicken', 279, 'Biryani', false, 720, 34, false, '🍚',
              'https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?auto=format&fit=crop&w=600&q=80'),
          (802, 'Veg Biryani', 'Fragrant rice with vegetables', 219, 'Biryani', true, 580, 12, false, '🍚',
              'https://images.unsplash.com/photo-1589302168068-964664d93dc0?auto=format&fit=crop&w=600&q=80'),
          (803, 'Raita', 'Cool and creamy', 49, 'Sides', true, 90, 4, true, '🥣',
              'https://images.unsplash.com/photo-1626200419199-391ae4be7a41?auto=format&fit=crop&w=600&q=80'),
          (804, 'Tandoori Chicken', 'Charred and smoky, half', 249, 'Starters', false, 380, 40, true, '🍗',
              'https://images.unsplash.com/photo-1599487488170-d11ec9c172f0?auto=format&fit=crop&w=600&q=80'),
        ],
      },
      {
        'id': 9,
        'name': 'Madras Meals',
        'cuisine': 'South Indian, Meals',
        'city': 'Chennai',
        'area': 'T Nagar',
        'rating': 4.6,
        'eta_min': 26,
        'emoji': '🍛',
        'image_url': 'https://images.unsplash.com/photo-1610192244261-3f33de3f55e4?auto=format&fit=crop&w=900&q=80',
        'dining': true,
        'price_for_two': 450,
        'items': [
          (901, 'Full Meals', 'Rice, sambar, rasam, poriyal, curd', 169, 'Meals', true, 650, 16, false, '🍛',
              'https://images.unsplash.com/photo-1610192244261-3f33de3f55e4?auto=format&fit=crop&w=600&q=80'),
          (902, 'Chicken Chettinad', 'Peppery Chettinad curry', 249, 'Mains', false, 520, 30, false, '🍗',
              'https://images.unsplash.com/photo-1603894584373-5ac82b2ae398?auto=format&fit=crop&w=600&q=80'),
          (903, 'Curd Rice', 'Cooling and light', 89, 'Meals', true, 300, 8, true, '🍚',
              'https://images.unsplash.com/photo-1596797038530-2c107229654b?auto=format&fit=crop&w=600&q=80'),
          (904, 'Filter Kaapi', 'Madras classic', 40, 'Drinks', true, 90, 2, false, '☕',
              'https://images.unsplash.com/photo-1509042239860-f550ce710b93?auto=format&fit=crop&w=600&q=80'),
        ],
      },
      {
        'id': 10,
        'name': 'Crust & Crumb',
        'cuisine': 'Pizza, Italian',
        'city': 'Pune',
        'area': 'Aundh',
        'rating': 4.6,
        'eta_min': 24,
        'emoji': '🍕',
        'image_url': 'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?auto=format&fit=crop&w=900&q=80',
        'dining': true,
        'price_for_two': 850,
        'items': [
          (1001, 'Wood-Fired Pepperoni', 'Crispy crust, pepperoni, mozzarella', 349, 'Pizza', false, 740, 32, false, '🍕',
              'https://images.unsplash.com/photo-1628840042765-356cda07504e?auto=format&fit=crop&w=600&q=80'),
          (1002, 'Pesto Burrata Pizza', 'Fresh basil pesto and creamy burrata', 379, 'Pizza', true, 680, 26, false, '🍕',
              'https://images.unsplash.com/photo-1574071318508-1cdbab80d002?auto=format&fit=crop&w=600&q=80'),
          (1003, 'Garlic Breadsticks', 'Herb butter & marinara dip', 129, 'Sides', true, 320, 8, false, '🥖',
              'https://images.unsplash.com/photo-1619535860434-ba1d8fa12536?auto=format&fit=crop&w=600&q=80'),
        ],
      },
      {
        'id': 11,
        'name': 'Royal Nizami Biryani',
        'cuisine': 'Biryani, Mughlai',
        'city': 'Pune',
        'area': 'Kothrud',
        'rating': 4.7,
        'eta_min': 29,
        'emoji': '🍚',
        'image_url': 'https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?auto=format&fit=crop&w=900&q=80',
        'dining': true,
        'price_for_two': 750,
        'items': [
          (1101, 'Hyderabadi Chicken Biryani', 'Saffron basmati, tender chicken, mirchi ka salan', 289, 'Biryani', false, 710, 35, false, '🍚',
              'https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?auto=format&fit=crop&w=600&q=80'),
          (1102, 'Paneer Dum Biryani', 'Charred paneer, mint, caramelized onions', 249, 'Biryani', true, 590, 20, false, '🍚',
              'https://images.unsplash.com/photo-1589302168068-964664d93dc0?auto=format&fit=crop&w=600&q=80'),
          (1103, 'Chicken Seekh Kebab', 'Juicy skewered kebabs with mint chutney', 229, 'Starters', false, 340, 36, true, '🍢',
              'https://images.unsplash.com/photo-1599487488170-d11ec9c172f0?auto=format&fit=crop&w=600&q=80'),
        ],
      },
      {
        'id': 12,
        'name': 'Udupi Sagar',
        'cuisine': 'South Indian, Breakfast',
        'city': 'Pune',
        'area': 'Shivajinagar',
        'rating': 4.5,
        'eta_min': 20,
        'emoji': '🥞',
        'image_url': 'https://images.unsplash.com/photo-1630383249896-424e482df921?auto=format&fit=crop&w=900&q=80',
        'dining': true,
        'price_for_two': 350,
        'items': [
          (1201, 'Ghee Roast Masala Dosa', 'Golden crispy dosa with coconut chutney', 129, 'Breakfast', true, 410, 9, false, '🥞',
              'https://images.unsplash.com/photo-1630383249896-424e482df921?auto=format&fit=crop&w=600&q=80'),
          (1202, 'Medu Vada Sambar', 'Two crisp vadas soaked in hot sambar', 99, 'Breakfast', true, 290, 8, true, '🍩',
              'https://images.unsplash.com/photo-1589301760014-d929f3979dbc?auto=format&fit=crop&w=600&q=80'),
          (1203, 'Filter Coffee', 'Authentic brass davara filter coffee', 45, 'Drinks', true, 75, 2, false, '☕',
              'https://images.unsplash.com/photo-1509042239860-f550ce710b93?auto=format&fit=crop&w=600&q=80'),
        ],
      },
      {
        'id': 13,
        'name': 'Tandoor Express',
        'cuisine': 'Indian, Kebabs',
        'city': 'Pune',
        'area': 'Hinjewadi',
        'rating': 4.4,
        'eta_min': 27,
        'emoji': '🍗',
        'image_url': 'https://images.unsplash.com/photo-1599487488170-d11ec9c172f0?auto=format&fit=crop&w=900&q=80',
        'dining': false,
        'price_for_two': 600,
        'items': [
          (1301, 'Tandoori Chicken Half', 'Clay-oven roasted spiced chicken', 269, 'Starters', false, 390, 42, true, '🍗',
              'https://images.unsplash.com/photo-1599487488170-d11ec9c172f0?auto=format&fit=crop&w=600&q=80'),
          (1302, 'Paneer Tikka Roll', 'Charred paneer wrapped in flaky paratha', 169, 'Wraps', true, 440, 21, true, '🌯',
              'https://images.unsplash.com/photo-1626700051175-6818013e1d4f?auto=format&fit=crop&w=600&q=80'),
          (1303, 'Rajma Chawal Bowl', 'Comforting homestyle kidney beans & rice', 159, 'Bowls', true, 460, 16, true, '🍛',
              'https://images.unsplash.com/photo-1546833999-b9f581a1996d?auto=format&fit=crop&w=600&q=80'),
        ],
      },
      {
        'id': 14,
        'name': 'Wok & Roll',
        'cuisine': 'Chinese, Asian',
        'city': 'Pune',
        'area': 'Kalyani Nagar',
        'rating': 4.5,
        'eta_min': 25,
        'emoji': '🥟',
        'image_url': 'https://images.unsplash.com/photo-1585032226651-759b368d7246?auto=format&fit=crop&w=900&q=80',
        'dining': true,
        'price_for_two': 700,
        'items': [
          (1401, 'Steamed Chicken Dimsum', '6 delicate dumplings with chilli oil', 199, 'Starters', false, 290, 24, true, '🥟',
              'https://images.unsplash.com/photo-1496116218417-1a781b1c416c?auto=format&fit=crop&w=600&q=80'),
          (1402, 'Burnt Garlic Fried Rice', 'Fragrant wok-tossed rice with veggies', 179, 'Mains', true, 490, 11, false, '🍚',
              'https://images.unsplash.com/photo-1603133872878-684f208fb84b?auto=format&fit=crop&w=600&q=80'),
          (1403, 'Kung Pao Tofu', 'Crispy tofu, peanuts, bell peppers', 219, 'Mains', true, 380, 22, true, '🍲',
              'https://images.unsplash.com/photo-1540420773420-3366772f4999?auto=format&fit=crop&w=600&q=80'),
        ],
      },
      {
        'id': 15,
        'name': 'Smash Burger Co.',
        'cuisine': 'Burgers, Shakes',
        'city': 'Pune',
        'area': 'FC Road',
        'rating': 4.6,
        'eta_min': 21,
        'emoji': '🍔',
        'image_url': 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?auto=format&fit=crop&w=900&q=80',
        'dining': false,
        'price_for_two': 500,
        'items': [
          (1501, 'Double Smash Burger', 'Two seared patties, cheddar, pickles', 249, 'Burgers', false, 710, 36, false, '🍔',
              'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?auto=format&fit=crop&w=600&q=80'),
          (1502, 'Truffle Mushroom Burger', 'Roasted mushrooms, swiss cheese, brioche', 219, 'Burgers', true, 540, 18, false, '🍔',
              'https://images.unsplash.com/photo-1520072959219-c595dc870360?auto=format&fit=crop&w=600&q=80'),
          (1503, 'Belgian Chocolate Shake', 'Thick dark chocolate milkshake', 139, 'Drinks', true, 360, 8, false, '🥤',
              'https://images.unsplash.com/photo-1572490122747-3968b75cc699?auto=format&fit=crop&w=600&q=80'),
        ],
      },
    ];

    for (final s in specs) {
      final rest = Map<String, dynamic>.from(s)..remove('items');
      _restaurants.add(rest);
      final items = s['items'] as List;
      for (final it in items) {
        _menuItems.add({
          'id': it.$1,
          'restaurant_id': rest['id'],
          'restaurant_name': rest['name'],
          'name': it.$2,
          'description': it.$3,
          'price': it.$4,
          'category': it.$5,
          'veg': it.$6,
          'calories': it.$7,
          'protein': it.$8,
          'healthy': it.$9,
          'emoji': it.$10,
          'image_url': it.$11,
        });
      }
    }

    final pastTime = DateTime.now().toUtc().subtract(const Duration(hours: 3));
    _orders.add({
      'id': 1041,
      'restaurant_id': 1,
      'restaurant_name': 'The Urban Kitchen',
      'restaurant_emoji': '🍛',
      'status': 'delivered',
      'label': 'Delivered',
      'subtotal': 388,
      'delivery_fee': 30,
      'discount': 50,
      'total': 368,
      'payment_method': 'wallet',
      'address': _user['address'],
      'coupon': 'WELCOME50',
      'created_at': pastTime.toIso8601String(),
      '_placed_at': pastTime,
      'items': [
        {'name': 'Paneer Tikka Bowl', 'price': 189, 'qty': 1},
        {'name': 'Dal Makhani', 'price': 199, 'qty': 1},
      ],
    });

    _txns.addAll([
      {
        'id': 500,
        'amount': 500,
        'points': 100,
        'kind': 'topup',
        'description': 'Welcome bonus & top-up',
        'created_at': pastTime.subtract(const Duration(hours: 2)).toIso8601String(),
      },
      {
        'id': 499,
        'amount': -368,
        'points': 36,
        'kind': 'order',
        'description': 'Order #1041 at The Urban Kitchen',
        'created_at': pastTime.toIso8601String(),
      },
    ]);

    _vouchers.add({
      'id': 300,
      'code': 'TB-GIFT500',
      'from': 'Meera Nair',
      'recipient_name': 'Aarav Sharma',
      'recipient_city': 'Pune',
      'amount': 250,
      'message': 'Treat yourself to dinner tonight!',
      'status': 'sent',
      'claimed_by_me': false,
      'created_at': pastTime.toIso8601String(),
    });
  }

  Future<dynamic> handle(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    final q = query ?? const {};
    final b = body ?? const {};

    // Auth
    if (method == 'POST' && path == '/auth/login') {
      final email = (b['email'] ?? '').toString().trim();
      if (email.isNotEmpty) _user['email'] = email;
      return {'token': 'static-demo-token', 'user': Map<String, dynamic>.from(_user)};
    }
    if (method == 'POST' && path == '/auth/register') {
      _user = {
        'id': 1,
        'name': (b['name'] ?? 'Foodie').toString().trim(),
        'email': (b['email'] ?? 'user@timelybite.app').toString().trim(),
        'city': (b['city'] ?? 'Pune').toString(),
        'address': 'Koregaon Park, ${(b['city'] ?? 'Pune')}',
        'wallet': 200,
        'points': 100,
      };
      return {'token': 'static-demo-token', 'user': Map<String, dynamic>.from(_user)};
    }

    // Profile
    if (method == 'GET' && path == '/me') {
      return Map<String, dynamic>.from(_user);
    }
    if (method == 'PUT' && path == '/me') {
      if (b['name'] != null) _user['name'] = b['name'];
      if (b['city'] != null) _user['city'] = b['city'];
      if (b['address'] != null) _user['address'] = b['address'];
      return Map<String, dynamic>.from(_user);
    }

    // Restaurants & Menus
    if (method == 'GET' && path == '/restaurants') {
      var list = _restaurants.where((r) => q['city'] == null || r['city'] == q['city']).toList();
      if (q['dining'] == 'true') {
        list = list.where((r) => r['dining'] == true).toList();
      }
      if (q['cuisine'] != null && q['cuisine']!.isNotEmpty) {
        final cu = q['cuisine']!.toLowerCase();
        list = list.where((r) => (r['cuisine'] as String).toLowerCase().contains(cu)).toList();
      }
      if (q['q'] != null && q['q']!.trim().isNotEmpty) {
        final term = q['q']!.trim().toLowerCase();
        list = list.where((r) {
          if ((r['name'] as String).toLowerCase().contains(term)) return true;
          if ((r['cuisine'] as String).toLowerCase().contains(term)) return true;
          return _menuItems.any((m) =>
              m['restaurant_id'] == r['id'] && (m['name'] as String).toLowerCase().contains(term));
        }).toList();
      }
      return list;
    }

    final restMatch = RegExp(r'^/restaurants/(\d+)$').firstMatch(path);
    if (method == 'GET' && restMatch != null) {
      final id = int.parse(restMatch.group(1)!);
      final r = _restaurants.firstWhere((e) => e['id'] == id, orElse: () => throw ApiException('Restaurant not found'));
      final menu = _menuItems.where((m) => m['restaurant_id'] == id).toList();
      return {...r, 'menu': menu};
    }

    // Healthy dishes
    if (method == 'GET' && path == '/healthy/dishes') {
      final city = q['city'];
      final maxCal = int.tryParse(q['max_calories'] ?? '500') ?? 500;
      final minPro = int.tryParse(q['min_protein'] ?? '0') ?? 0;
      final vegOnly = q['veg'] == 'true';
      final cityRestIds = _restaurants.where((r) => city == null || r['city'] == city).map((r) => r['id']).toSet();
      return _menuItems.where((m) {
        if (!cityRestIds.contains(m['restaurant_id'])) return false;
        if ((m['calories'] as int) > maxCal) return false;
        if ((m['protein'] as int) < minPro) return false;
        if (vegOnly && m['veg'] != true) return false;
        return true;
      }).toList();
    }

    // Quotes & Orders
    if (method == 'POST' && path == '/orders/quote') {
      return _computeQuote(b);
    }
    if (method == 'POST' && path == '/orders') {
      final quote = _computeQuote(b);
      final pay = (b['payment_method'] ?? 'wallet').toString();
      final total = quote['total'] as int;
      if (pay == 'wallet') {
        if ((_user['wallet'] as int) < total) {
          throw ApiException('Insufficient wallet balance. Top up or choose Cash on Delivery.');
        }
        _user['wallet'] = (_user['wallet'] as int) - total;
      }
      final pointsUsed = quote['points_used'] as int;
      final earned = total ~/ 10;
      _user['points'] = (_user['points'] as int) - pointsUsed + earned;

      final vId = b['voucher_id'] as int?;
      if (vId != null) {
        for (final v in _vouchers) {
          if (v['id'] == vId) v['status'] = 'used';
        }
      }

      final rest = _restaurants.firstWhere((r) => r['id'] == b['restaurant_id']);
      final id = _nextOrderId++;
      final nowUtc = DateTime.now().toUtc();
      final order = {
        'id': id,
        'restaurant_id': rest['id'],
        'restaurant_name': rest['name'],
        'restaurant_emoji': rest['emoji'],
        'status': 'placed',
        'label': 'Order placed',
        'subtotal': quote['subtotal'],
        'delivery_fee': quote['delivery_fee'],
        'discount': quote['discount'],
        'total': total,
        'payment_method': pay,
        'address': (b['address'] ?? _user['address']).toString(),
        'coupon': b['coupon'],
        'created_at': nowUtc.toIso8601String(),
        '_placed_at': nowUtc,
        'items': quote['lines'],
      };
      _orders.insert(0, order);
      _txns.insert(0, {
        'id': _nextTxnId++,
        'amount': pay == 'wallet' ? -total : 0,
        'points': earned - pointsUsed,
        'kind': 'order',
        'description': 'Order #$id at ${rest['name']}',
        'created_at': nowUtc.toIso8601String(),
      });
      return _serializeOrder(order);
    }

    if (method == 'GET' && path == '/orders') {
      return _orders.map(_serializeOrder).toList();
    }

    final trackMatch = RegExp(r'^/orders/(\d+)/tracking$').firstMatch(path);
    if (method == 'GET' && trackMatch != null) {
      final id = int.parse(trackMatch.group(1)!);
      final o = _orders.firstWhere((e) => e['id'] == id, orElse: () => throw ApiException('Order not found'));
      return _trackingOf(o);
    }

    final cancelOrderMatch = RegExp(r'^/orders/(\d+)/cancel$').firstMatch(path);
    if (method == 'POST' && cancelOrderMatch != null) {
      final id = int.parse(cancelOrderMatch.group(1)!);
      final o = _orders.firstWhere((e) => e['id'] == id, orElse: () => throw ApiException('Order not found'));
      final t = _trackingOf(o);
      if (t['status'] == 'delivered' || t['status'] == 'cancelled') {
        throw ApiException('This order can no longer be cancelled');
      }
      o['status'] = 'cancelled';
      o['label'] = 'Cancelled';
      if (o['payment_method'] == 'wallet') {
        final refund = o['total'] as int;
        _user['wallet'] = (_user['wallet'] as int) + refund;
        _txns.insert(0, {
          'id': _nextTxnId++,
          'amount': refund,
          'points': 0,
          'kind': 'refund',
          'description': 'Cancelled order #$id',
          'created_at': DateTime.now().toUtc().toIso8601String(),
        });
      }
      return _serializeOrder(o);
    }

    // Dining reservations
    if (method == 'GET' && path == '/reservations') {
      return _reservations;
    }
    if (method == 'POST' && path == '/reservations') {
      final rid = b['restaurant_id'] as int;
      final rest = _restaurants.firstWhere((r) => r['id'] == rid);
      final res = {
        'id': _nextResId++,
        'restaurant_id': rid,
        'restaurant_name': rest['name'],
        'slot': b['slot'],
        'guests': b['guests'],
        'status': 'confirmed',
      };
      _reservations.insert(0, res);
      return res;
    }
    final cancelResMatch = RegExp(r'^/reservations/(\d+)/cancel$').firstMatch(path);
    if (method == 'POST' && cancelResMatch != null) {
      final id = int.parse(cancelResMatch.group(1)!);
      for (final r in _reservations) {
        if (r['id'] == id) r['status'] = 'cancelled';
      }
      return {'ok': true};
    }

    // Wallet
    if (method == 'GET' && path == '/wallet') {
      return {
        'wallet': _user['wallet'],
        'points': _user['points'],
        'coupons': [
          {'code': 'WELCOME50', 'text': 'Flat ₹50 off on orders above ₹199 (once)'},
          {'code': 'TIMELY20', 'text': 'Flat ₹20 off on orders above ₹149'},
        ],
        'transactions': _txns,
      };
    }
    if (method == 'POST' && path == '/wallet/topup') {
      final amt = (b['amount'] as num).toInt();
      _user['wallet'] = (_user['wallet'] as int) + amt;
      _txns.insert(0, {
        'id': _nextTxnId++,
        'amount': amt,
        'points': 0,
        'kind': 'topup',
        'description': 'Wallet top-up',
        'created_at': DateTime.now().toUtc().toIso8601String(),
      });
      return {'wallet': _user['wallet']};
    }

    // Gifts ("Let Them Choose")
    if (method == 'GET' && path == '/gifts/sent') {
      return _vouchers.where((v) => v['from'] == _user['name'] || v['from'] == null).toList();
    }
    if (method == 'GET' && path == '/gifts/mine') {
      return _vouchers.where((v) => v['claimed_by_me'] == true).toList();
    }
    if (method == 'POST' && path == '/gifts') {
      final amt = (b['amount'] as num).toInt();
      if ((_user['wallet'] as int) < amt) {
        throw ApiException('Insufficient wallet balance for this gift');
      }
      _user['wallet'] = (_user['wallet'] as int) - amt;
      final code = 'TB-${1000 + Random().nextInt(9000)}';
      final v = {
        'id': _nextVoucherId++,
        'code': code,
        'recipient_name': b['recipient_name'],
        'recipient_city': b['recipient_city'],
        'amount': amt,
        'message': b['message'] ?? '',
        'status': 'sent',
        'claimed_by_me': false,
        'created_at': DateTime.now().toUtc().toIso8601String(),
      };
      _vouchers.insert(0, v);
      _txns.insert(0, {
        'id': _nextTxnId++,
        'amount': -amt,
        'points': 0,
        'kind': 'gift',
        'description': 'Gift voucher for ${b['recipient_name']}',
        'created_at': DateTime.now().toUtc().toIso8601String(),
      });
      return v;
    }
    if (method == 'POST' && path == '/gifts/claim') {
      final code = (b['code'] ?? '').toString().trim().toUpperCase();
      final idx = _vouchers.indexWhere((v) => v['code'] == code);
      if (idx == -1) {
        throw ApiException('Voucher code not found. Try TB-GIFT500!');
      }
      final v = _vouchers[idx];
      if (v['status'] != 'sent') {
        throw ApiException('This voucher has already been claimed');
      }
      v['status'] = 'claimed';
      v['claimed_by_me'] = true;
      return v;
    }

    // Arcade
    if (method == 'GET' && path == '/arcade/leaderboard') {
      final list = [
        ..._leaderboard,
        {'name': _user['name'], 'best': _myBestScore},
      ]..sort((a, b) => (b['best'] as int).compareTo(a['best'] as int));
      return list.take(5).toList();
    }
    if (method == 'POST' && path == '/arcade/score') {
      final score = (b['score'] as num).toInt();
      if (score > _myBestScore) _myBestScore = score;
      final rawReward = (score ~/ 20).clamp(0, 30);
      final remainingCap = max(0, 50 - _todayArcadeReward);
      final reward = min(rawReward, remainingCap);
      if (reward > 0) {
        _todayArcadeReward += reward;
        _user['points'] = (_user['points'] as int) + reward;
        _txns.insert(0, {
          'id': _nextTxnId++,
          'amount': 0,
          'points': reward,
          'kind': 'arcade',
          'description': 'Bite Arcade reward (Score $score)',
          'created_at': DateTime.now().toUtc().toIso8601String(),
        });
      }
      return {'reward': reward, 'daily_cap_reached': remainingCap == 0};
    }

    // Support
    if (method == 'GET' && path == '/support/tickets') {
      return _tickets;
    }
    if (method == 'POST' && path == '/support/tickets') {
      final orderId = b['order_id'] as int;
      final issue = (b['issue'] ?? 'other').toString();
      final order = _orders.firstWhere((o) => o['id'] == orderId);
      final total = order['total'] as int;
      var refund = 0;
      var resolution = 'Our team is reviewing your request and will get back within 24 hours.';
      var status = 'under_review';
      if (issue == 'missing_item' || issue == 'wrong_item') {
        refund = (total * 0.4).round();
        resolution = 'Instant ₹$refund refund credited to your Timely Bite wallet.';
        status = 'resolved';
      } else if (issue == 'late_delivery') {
        refund = min(50, total);
        resolution = 'Sorry for the delay! ₹$refund credited to your wallet.';
        status = 'resolved';
      } else if (issue == 'quality') {
        refund = (total * 0.5).round();
        resolution = 'We value quality. ₹$refund refunded to your wallet.';
        status = 'resolved';
      }
      if (refund > 0) {
        _user['wallet'] = (_user['wallet'] as int) + refund;
        _txns.insert(0, {
          'id': _nextTxnId++,
          'amount': refund,
          'points': 0,
          'kind': 'refund',
          'description': 'Support refund for Order #$orderId',
          'created_at': DateTime.now().toUtc().toIso8601String(),
        });
      }
      final t = {
        'id': _nextTicketId++,
        'order_id': orderId,
        'issue': issue,
        'status': status,
        'resolution': resolution,
        'refund': refund,
        'created_at': DateTime.now().toUtc().toIso8601String(),
      };
      _tickets.insert(0, t);
      return t;
    }

    throw ApiException('Endpoint not supported in static mode: $path');
  }

  Map<String, dynamic> _computeQuote(Map<String, dynamic> b) {
    final restId = b['restaurant_id'] as int;
    final rest = _restaurants.firstWhere((r) => r['id'] == restId);
    final items = (b['items'] as List).cast<Map<String, dynamic>>();
    var subtotal = 0;
    final lines = <Map<String, dynamic>>[];
    for (final line in items) {
      final item = _menuItems.firstWhere((m) => m['id'] == line['item_id']);
      final qty = (line['qty'] as num).toInt();
      subtotal += (item['price'] as int) * qty;
      lines.add({'name': item['name'], 'price': item['price'], 'qty': qty});
    }
    final fee = subtotal >= 499 ? 0 : 30;
    var remaining = subtotal + fee;

    var couponOff = 0;
    final coupon = (b['coupon'] ?? '').toString().trim().toUpperCase();
    if (coupon.isNotEmpty) {
      if (coupon == 'WELCOME50') {
        if (subtotal < 199) throw ApiException('WELCOME50 needs a minimum order of ₹199');
        couponOff = min(50, remaining);
      } else if (coupon == 'TIMELY20') {
        if (subtotal < 149) throw ApiException('TIMELY20 needs a minimum order of ₹149');
        couponOff = min(20, remaining);
      } else {
        throw ApiException('Invalid coupon code');
      }
      remaining -= couponOff;
    }

    var voucherOff = 0;
    final vId = b['voucher_id'] as int?;
    if (vId != null) {
      final v = _vouchers.firstWhere((e) => e['id'] == vId);
      if ((v['recipient_city'] as String).toLowerCase() != (rest['city'] as String).toLowerCase()) {
        throw ApiException('This voucher works only in ${v['recipient_city']}');
      }
      voucherOff = min(v['amount'] as int, remaining);
      remaining -= voucherOff;
    }

    final reqPoints = (b['use_points'] as num?)?.toInt() ?? 0;
    final usablePoints = min(reqPoints, (_user['points'] as int));
    final pointsUsed = (usablePoints ~/ 100) * 100;
    final pointsOff = min(pointsUsed ~/ 10, remaining);
    remaining -= pointsOff;

    return {
      'subtotal': subtotal,
      'delivery_fee': fee,
      'coupon_off': couponOff,
      'voucher_off': voucherOff,
      'points_off': pointsOff,
      'points_used': pointsUsed,
      'discount': couponOff + voucherOff + pointsOff,
      'total': remaining,
      'earn_points': remaining ~/ 10,
      'lines': lines,
    };
  }

  Map<String, dynamic> _trackingOf(Map<String, dynamic> o) {
    if (o['status'] == 'cancelled') {
      return {'order_id': o['id'], 'status': 'cancelled', 'label': 'Cancelled', 'stage': -1, 'progress': 0.0, 'eta_min': 0};
    }
    if (o['status'] == 'delivered') {
      return {'order_id': o['id'], 'status': 'delivered', 'label': 'Delivered', 'stage': 3, 'progress': 1.0, 'eta_min': 0};
    }
    final placedAt = o['_placed_at'] as DateTime;
    final elapsed = DateTime.now().toUtc().difference(placedAt).inSeconds;
    const stageSec = 8; // crisp 8s per stage in static demo mode
    final stage = (elapsed ~/ stageSec).clamp(0, 3);
    const stages = ['placed', 'preparing', 'out_for_delivery', 'delivered'];
    const labels = ['Order placed', 'Preparing your food', 'On the way', 'Delivered'];
    double progress = 0.0;
    if (stage == 2) progress = ((elapsed - 2 * stageSec) / stageSec).clamp(0.0, 1.0);
    if (stage == 3) progress = 1.0;
    final eta = stage == 3 ? 0 : max(1, ((3 * stageSec - elapsed) / stageSec * 6).round());
    return {
      'order_id': o['id'],
      'status': stages[stage],
      'label': labels[stage],
      'stage': stage,
      'progress': double.parse(progress.toStringAsFixed(2)),
      'eta_min': eta,
    };
  }

  Map<String, dynamic> _serializeOrder(Map<String, dynamic> o) {
    final t = _trackingOf(o);
    return {
      ...o,
      'status': t['status'],
      'label': t['label'],
    }..remove('_placed_at');
  }
}
