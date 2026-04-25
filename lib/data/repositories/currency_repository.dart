import 'package:flutter_swift/services/country_service.dart';
import 'package:flutter_swift/services/currency_service.dart';
import 'package:flutter_swift/services/storage_service.dart';

class CurrencyRepository {
  Future<Map<String, double>> fetchRates(String baseCurrency) async {
    final rates = await CurrencyService.fetchRates(baseCurrency);
    await StorageService.saveAllLiveRates(rates);
    await StorageService.saveTimestamp(DateTime.now().toString());
    return rates;
  }

  Future<Map<String, double>?> getCachedRates() async {
    return await StorageService.getAllLiveRates();
  }

  Future<Map<String, dynamic>> fetchCurrencyByCountry(String countryCode) async {
    return await CountryService.fetchCurrencyByCountry(countryCode);
  }

  Future<List<Map<String, String>>> fetchSecondaryCountries(String countryCode) async {
    return await CountryService.fetchSecondaryCountries(countryCode);
  }

  Future<void> saveCountryUI(
    Map<String, dynamic> primaryMoney,
    List<Map<String, String>> secondaryNodes,
  ) async {
    await StorageService.saveCountryUI(primaryMoney, secondaryNodes);
  }

  Future<Map<String, String>?> getCachedPrimaryMoney() async {
    return await StorageService.getPrimaryMoney();
  }

  Future<List<Map<String, String>>?> getCachedSecondaryNodes() async {
    return await StorageService.getSecondaryNodes();
  }

  Future<List<Map<String, String>>> fetchAllCountries() async {
    return await CountryService.fetchAllCountries();
  }

  Future<String?> getBaseCurrency() async {
    return await StorageService.getBaseCurrency();
  }

  Future<void> saveBaseCurrency(String currencyCode) async {
    await StorageService.saveBaseCurrency(currencyCode);
  }
}
