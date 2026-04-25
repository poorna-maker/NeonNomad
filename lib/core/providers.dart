import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/repositories/currency_repository.dart';
import '../data/repositories/location_repository.dart';

final currencyRepositoryProvider = Provider((ref) => CurrencyRepository());
final locationRepositoryProvider = Provider((ref) => LocationRepository());
