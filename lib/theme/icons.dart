import 'package:flutter/material.dart';

IconData iconFor(String key) {
  switch (key) {
    case 'food':
      return Icons.restaurant_rounded;
    case 'transport':
      return Icons.directions_car_filled_rounded;
    case 'shopping':
      return Icons.shopping_bag_rounded;
    case 'salary':
      return Icons.payments_rounded;
    case 'electricity':
      return Icons.bolt_rounded;
    case 'internet':
      return Icons.wifi_rounded;
    case 'entertainment':
      return Icons.movie_rounded;
    case 'utilities':
      return Icons.water_drop_rounded;
    case 'rent':
      return Icons.home_rounded;
    case 'health':
      return Icons.favorite_rounded;
    case 'education':
      return Icons.school_rounded;
    case 'business':
      return Icons.storefront_rounded;
    case 'gift':
      return Icons.card_giftcard_rounded;
    case 'loan':
      return Icons.account_balance_wallet_rounded;
    case 'tv':
      return Icons.live_tv_rounded;
    case 'travel':
      return Icons.flight_rounded;
    case 'phone':
      return Icons.smartphone_rounded;
    case 'piggy':
      return Icons.savings_rounded;
    case 'cash':
      return Icons.payments_rounded;
    case 'bank':
      return Icons.account_balance_rounded;
    case 'mpesa':
      return Icons.phone_android_rounded;
    default:
      return Icons.category_rounded;
  }
}
