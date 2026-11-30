import 'package:flutter/material.dart';

/// Huit couleurs au choix pour une catégorie (on stocke l'indice).
const kCategoryColors = <Color>[
  Color(0xFFD4537E), // rose
  Color(0xFF378ADD), // bleu
  Color(0xFFBA7517), // ambre
  Color(0xFF1D9E75), // vert d'eau
  Color(0xFF7F77DD), // violet
  Color(0xFFD85A30), // corail
  Color(0xFF639922), // vert
  Color(0xFF888780), // gris
];

/// Douze icônes au choix (on stocke la clé).
const kCategoryIcons = <String, IconData>{
  'folder': Icons.folder_outlined,
  'cake': Icons.cake_outlined,
  'heart': Icons.favorite_border,
  'group': Icons.group_outlined,
  'restaurant': Icons.restaurant_outlined,
  'movie': Icons.movie_outlined,
  'flight': Icons.flight_outlined,
  'home': Icons.home_outlined,
  'work': Icons.work_outline,
  'party': Icons.celebration_outlined,
  'shopping': Icons.shopping_bag_outlined,
  'pets': Icons.pets_outlined,
};

Color categoryColor(int index) => kCategoryColors[index % kCategoryColors.length];

IconData categoryIcon(String key) => kCategoryIcons[key] ?? Icons.folder_outlined;
