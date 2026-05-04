/// Maps grocery item IDs to free ingredient image URLs.
///
/// Uses TheMealDB free ingredient images (transparent PNGs).
/// Items without a mapping gracefully fall back to category emoji.
class ItemImageHelper {
  static const _base = 'https://www.themealdb.com/images/ingredients';

  /// Curated map: item_id → TheMealDB ingredient name.
  static const _map = <String, String>{
    // ── Dals & Pulses ──
    'toor_dal': 'Red Lentils',
    'chana_dal': 'Lentils',
    'moong_dal': 'Green Lentils',
    'urad_dal': 'Urad Dal',
    'masoor_dal': 'Red Lentils',
    'rajma': 'Kidney Beans',
    'chole': 'Chickpeas',
    'moong_whole': 'Green Lentils',

    // ── Rice & Flour ──
    'basmati_rice': 'Rice',
    'sona_masoori': 'Rice',
    'wheat_flour': 'Plain Flour',
    'maida': 'Plain Flour',
    'besan': 'Chickpea Flour',
    'sooji': 'Semolina',
    'rice_flour': 'Rice Flour',
    'poha': 'Rice',
    'quinoa': 'Rice',

    // ── Cooking Oil ──
    'mustard_oil': 'Vegetable Oil',
    'sunflower_oil': 'Vegetable Oil',
    'groundnut_oil': 'Vegetable Oil',
    'coconut_oil': 'Coconut Oil',
    'ghee': 'Ghee',
    'saffola_oil': 'Vegetable Oil',
    'olive_oil': 'Olive Oil',

    // ── Spices & Masala ──
    'turmeric_powder': 'Turmeric',
    'red_chilli_powder': 'Chilli Powder',
    'coriander_powder': 'Coriander',
    'cumin_powder': 'Cumin',
    'garam_masala': 'Garam Masala',
    'cumin_seeds': 'Cumin Seeds',
    'mustard_seeds': 'Mustard',
    'chana_masala': 'Garam Masala',
    'kitchen_king': 'Mixed Spice',
    'pav_bhaji_masala': 'Garam Masala',
    'biryani_masala': 'Garam Masala',
    'black_pepper': 'Black Pepper',
    'cinnamon': 'Cinnamon',
    'cloves': 'Cloves',
    'cardamom': 'Cardamom',
    'bay_leaves': 'Bay Leaves',
    'ajwain': 'Cumin Seeds',
    'hing': 'Garam Masala',
    'fennel_seeds': 'Fennel Seeds',
    'fenugreek_seeds': 'Fenugreek',
    'dry_red_chilli': 'Red Chilli Flakes',
    'sesame_seeds': 'Sesame Seed Bread',
    'poppy_seeds': 'Poppy Seeds',
    'saffron': 'Saffron',
    'nutmeg': 'Nutmeg',

    // ── Essentials ──
    'salt': 'Salt',
    'sugar': 'Sugar',
    'jaggery': 'Muscovado Sugar',
    'coconut_powder': 'Desiccated Coconut',
    'baking_soda': 'Bicarbonate Of Soda',
    'coconut_milk': 'Coconut Milk',
    'condensed_milk': 'Condensed Milk',

    // ── Beverages ──
    'tea': 'Tea',
    'coffee': 'Coffee',
    'mineral_water': 'Water',
    'lassi': 'Milk',
    'buttermilk': 'Buttermilk',
    'juice': 'Orange Juice',

    // ── Dairy ──
    'milk': 'Milk',
    'curd': 'Natural Yogurt',
    'paneer': 'Feta',
    'butter': 'Butter',
    'cheese': 'Cheddar Cheese',
    'cream': 'Double Cream',
    'milk_powder': 'Milk',

    // ── Vegetables ──
    'onion': 'Onion',
    'tomato': 'Tomatoes',
    'potato': 'Potatoes',
    'green_chilli': 'Green Chilli',
    'ginger': 'Ginger',
    'garlic': 'Garlic',
    'coriander_leaves': 'Coriander Leaves',
    'spinach': 'Spinach',
    'cauliflower': 'Cauliflower',
    'cabbage': 'Cabbage',
    'capsicum': 'Red Pepper',
    'carrot': 'Carrots',
    'beans': 'Green Beans',
    'lady_finger': 'Courgettes',
    'brinjal': 'Aubergine',
    'cucumber': 'Cucumber',
    'peas': 'Peas',
    'lemon': 'Lemon',
    'curry_leaves': 'Bay Leaves',
    'mint_leaves': 'Mint',

    // ── Fruits ──
    'banana': 'Banana',
    'apple': 'Apples',
    'mango': 'Mango Chutney',
    'grapes': 'Grapes',
    'orange': 'Orange',
    'pomegranate': 'Raspberry',
    'guava': 'Pear',
    'papaya': 'Mango Chutney',

    // ── Sauces & Condiments ──
    'tomato_ketchup': 'Tomato Ketchup',
    'soy_sauce': 'Soy Sauce',
    'vinegar': 'Vinegar',
    'pickle_mango': 'Chutney',
    'pickle_mixed': 'Chutney',
    'tamarind': 'Tamarind Paste',
    'ginger_garlic_paste': 'Garlic',

    // ── Snacks & Instant ──
    'maggi_noodles': 'Noodles',
    'bread': 'Bread',
    'pav': 'Bread',
    'vermicelli': 'Vermicelli',

    // ── Dry Fruits & Nuts ──
    'peanuts': 'Peanuts',
    'cashew': 'Cashew Nuts',
    'almonds': 'Almonds',
    'raisins': 'Raisins',
    'dates': 'Dates',
    'walnuts': 'Walnuts',
    'mix_seeds': 'Sesame Seed Bread',
    'chia_seeds': 'Sesame Seed Bread',
    'flax_seeds': 'Sesame Seed Bread',
    'pumpkin_seeds': 'Peanuts',
    'sunflower_seeds': 'Peanuts',

    // ── Frozen Foods ──
    'frozen_peas': 'Peas',
    'frozen_corn': 'Sweetcorn',
    'ice_cream': 'Ice Cream',

    // ── Breakfast ──
    'oats': 'Porridge Oats',
    'honey': 'Honey',
    'jam': 'Raspberry Jam',
    'peanut_butter': 'Peanut Butter',

    // ── Eggs ──
    'eggs': 'Eggs',
  };

  /// Returns a network image URL for the given item ID,
  /// or `null` if no mapping exists (caller should show emoji).
  static String? getImageUrl(String itemId) {
    final name = _map[itemId];
    if (name == null) return null;
    return '$_base/$name.png';
  }

  /// Small variant (100×100) – faster to load.
  static String? getSmallImageUrl(String itemId) {
    final name = _map[itemId];
    if (name == null) return null;
    return '$_base/$name-Small.png';
  }
}
