import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_swift/core/providers.dart';
import 'package:flutter_swift/data/repositories/currency_repository.dart';
import 'package:flutter_swift/data/repositories/location_repository.dart';

class HomeState {
  final String baseCurrency;
  final String targetCurrency;
  final String targetName;
  final String targetFlag;
  final String targetSymbol;
  final List<Map<String, String>> secondaryCurrencies;
  final String location;
  final Map<String, double> liveRates;
  final List<Map<String, dynamic>> allCountryCurrencies;
  final bool isOffline;

  HomeState({
    required this.baseCurrency,
    required this.targetCurrency,
    required this.targetName,
    required this.targetFlag,
    required this.targetSymbol,
    required this.secondaryCurrencies,
    required this.location,
    required this.liveRates,
    required this.allCountryCurrencies,
    required this.isOffline,
  });

  HomeState copyWith({
    String? baseCurrency,
    String? targetCurrency,
    String? targetName,
    String? targetFlag,
    String? targetSymbol,
    List<Map<String, String>>? secondaryCurrencies,
    String? location,
    Map<String, double>? liveRates,
    bool? isOffline,
  }) {
    return HomeState(
      baseCurrency: baseCurrency ?? this.baseCurrency,
      targetCurrency: targetCurrency ?? this.targetCurrency,
      targetName: targetName ?? this.targetName,
      targetFlag: targetFlag ?? this.targetFlag,
      targetSymbol: targetSymbol ?? this.targetSymbol,
      secondaryCurrencies: secondaryCurrencies ?? this.secondaryCurrencies,
      location: location ?? this.location,
      liveRates: liveRates ?? this.liveRates,
      allCountryCurrencies: allCountryCurrencies ?? this.allCountryCurrencies,
      isOffline: isOffline ?? this.isOffline,
    );
  }
}

class HomeNotifier extends AsyncNotifier<HomeState> {
  late CurrencyRepository _currencyRepository;
  late LocationRepository _locationRepository;

  @override
  Future<HomeState> build() async {
    _currencyRepository = ref.watch(currencyRepositoryProvider);
    _locationRepository = ref.watch(locationRepositoryProvider);

    return await _init();
  }

  Future<HomeState> _init() async {
    try {
      final baseCurrencyFuture = _currencyRepository.getBaseCurrency();
      final locationFuture = _locationRepository.getLocation();
      final allCountriesFuture = _currencyRepository.fetchAllCountries();

      final savedBaseCurrency = await baseCurrencyFuture;
      final locationResult = await locationFuture;
      final allCountryResult = await allCountriesFuture;

      final String countryCode = locationResult.split(",").last.trim();
      Map<String, dynamic>? localMoney;
      List<Map<String, String>> secondaryCurrencies = [];

      try {
        localMoney = await _currencyRepository.fetchCurrencyByCountry(
          countryCode,
        );
        secondaryCurrencies = await _currencyRepository.fetchSecondaryCountries(
          countryCode,
        );

        await _currencyRepository.saveCountryUI(
          localMoney,
          secondaryCurrencies,
        );
      } catch (e) {
        localMoney = await _currencyRepository.getCachedPrimaryMoney();
        secondaryCurrencies =
            await _currencyRepository.getCachedSecondaryNodes() ?? [];
      }

      localMoney ??= {
        "code": "USD",
        "name": "United States Dollar",
        "flag": "🇺🇸",
        "symbol": "\$",
      };

      final String targetCurrency = localMoney["code"]!;
      final String finalBase = savedBaseCurrency ?? targetCurrency;

      Map<String, double> liveRates = {};
      bool isOffline = false;
      try {
        liveRates = await _currencyRepository.fetchRates(finalBase);
      } catch (e) {
        liveRates = await _currencyRepository.getCachedRates() ?? {};
        isOffline = true;
      }

      return HomeState(
        baseCurrency: finalBase,
        targetCurrency: targetCurrency,
        targetName: localMoney["name"]!,
        targetFlag: localMoney["flag"]!,
        targetSymbol: localMoney["symbol"]!,
        secondaryCurrencies: secondaryCurrencies,
        location: locationResult,
        liveRates: liveRates,
        allCountryCurrencies: allCountryResult,
        isOffline: isOffline,
      );
    } catch (e) {
      final cachedLocation = await _locationRepository.getCachedLocation();
      final cachedPrimary = await _currencyRepository.getCachedPrimaryMoney();
      final cachedSecondary =
          await _currencyRepository.getCachedSecondaryNodes() ?? [];
      final fallbackCountries = await _currencyRepository.fetchAllCountries();
      final cachedRates = await _currencyRepository.getCachedRates() ?? {};
      final cachedBase = await _currencyRepository.getBaseCurrency() ?? "USD";

      return HomeState(
        baseCurrency: cachedBase,
        targetCurrency: cachedPrimary?["code"] ?? "GBP",
        targetName: cachedPrimary?["name"] ?? "British Pound",
        targetFlag: cachedPrimary?["flag"] ?? "🇬🇧",
        targetSymbol: cachedPrimary?["symbol"] ?? "£",
        secondaryCurrencies: cachedSecondary,
        location: cachedLocation,
        liveRates: cachedRates,
        allCountryCurrencies: fallbackCountries,
        isOffline: true,
      );
    }
  }

  Future<void> updateBaseCurrency(String newCurrency) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      await _currencyRepository.saveBaseCurrency(newCurrency);

      Map<String, double> liveRates = {};
      bool isOffline = false;
      try {
        liveRates = await _currencyRepository.fetchRates(newCurrency);
      } catch (e) {
        liveRates = await _currencyRepository.getCachedRates() ?? {};
        isOffline = true;
      }

      final currentState = state.value!;
      return currentState.copyWith(
        baseCurrency: newCurrency,
        liveRates: liveRates,
        isOffline: isOffline,
      );
    });
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _init());
  }
}

final homeControllerProvider = AsyncNotifierProvider<HomeNotifier, HomeState>(
  () {
    return HomeNotifier();
  },
);
