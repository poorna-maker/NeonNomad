import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_swift/services/storage_service.dart';
import 'package:http/http.dart' as http;

class CountryService {
  static Future<Map<String, dynamic>> fetchCurrencyByCountry(
    String countryCode,
  ) async {
    final url = Uri.parse('https://restcountries.com/v3.1/alpha/$countryCode');

    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)[0];

        final currencies = data['currencies'];
        final String currencyCode = currencies.keys.first;
        final currencyDetails = currencies[currencyCode];
        return {
          "code": currencyCode,
          "name": currencyDetails['name'] ?? "Unknown",
          "symbol": currencyDetails['symbol'] ?? currencyCode,
          "flag": data['flag'] ?? "🌎",
        };
      } else {
        throw Exception("Currency Not Found!");
      }
    } catch (e) {
      return {
        "code": "USD",
        "name": "US Dollar",
        "symbol": "\$",
        "flag": "🇺🇸",
      };
    }
  }

  static Future<List<Map<String, String>>> fetchSecondaryCountries(
    String countryCode,
  ) async {
    final url = Uri.parse('https://restcountries.com/v3.1/alpha/$countryCode');

    try {
      final response = await http.get(url);

      List<Map<String, String>> secondaryCurrencies = [];

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)[0];

        final currencies = data['currencies'];
        for (var i = 1; i < currencies.length; i++) {
          final currencyCode = currencies.keys.elementAt(i);
          final currencyDetails = currencies[currencyCode];

          secondaryCurrencies.add({
            "code": currencyCode,
            "name": currencyDetails['name'] ?? "Unknown",
            "symbol": currencyDetails['symbol'] ?? currencyCode,
            "flag": data['flag'] ?? "🌎",
          });
        }

        return secondaryCurrencies;
      } else {
        throw Exception("Currency Not Found!");
      }
    } catch (e) {
      throw Exception("Network Error: $e");
    }
  }

  static Future<List<Map<String, String>>> fetchAllCountries() async {
    final url = Uri.parse(
      "https://restcountries.com/v3.1/all?fields=currencies,flag",
    );

    try {
      final response = await http.get(url).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        List<Map<String, String>> cleanCurrencies = [];

        for (var country in data) {
          if (country['currencies'] != null &&
              country['currencies'].isNotEmpty) {
            final currencies = country['currencies'];
            final String currencyCode = currencies.keys.first;
            final currencyDetails = currencies[currencyCode];

            cleanCurrencies.add({
              "code": currencyCode,
              "name": currencyDetails['name'] ?? "Unknown",
              "flag": country['flag'] ?? "🌎",
            });
          }
        }

        cleanCurrencies.sort((a, b) => a["name"]!.compareTo(b["name"]!));

        await StorageService.saveCurrenciesToVault(cleanCurrencies);

        return cleanCurrencies;
      } else {
        throw Exception("API Failed with status ${response.statusCode}");
      }
    } catch (e) {
      print("Network Error: $e. Attempting to load from local cache...");

      var offlineData = await StorageService.getSavedCurrenciesVault();

      if (offlineData != null && offlineData.isNotEmpty) {
        print("SUCCESS: Loaded ${offlineData.length} countries from Vault!");
        return offlineData;
      }

      print("Vault empty. Attempting to parse local JSON asset...");

      var fallbackList = await fetchAllCountriesOffline();

      if (fallbackList.isNotEmpty) {
        return fallbackList;
      }

      throw Exception(
        "CRITICAL: You are offline and have no cached data or assets.",
      );
    }
  }

  static Future<List<Map<String, String>>> fetchAllCountriesOffline() async {
    try {
      final jsonString = await rootBundle.loadString(
        "assets/fallbackcountries.json",
      );
      final data = jsonDecode(jsonString);

      List<Map<String, String>> cleanCurrencies = [];

      for (var country in data) {
        if (country['currencies'] != null && country['currencies'].isNotEmpty) {
          final currencies = country['currencies'];
          final String currencyCode = currencies.keys.first;
          final currencyDetails = currencies[currencyCode];

          cleanCurrencies.add({
            "code": currencyCode,
            "name": currencyDetails['name'] ?? "Unknown",
            "flag": country['flag'] ?? "🌎",
          });
        }
      }

      cleanCurrencies.sort((a, b) => a["name"]!.compareTo(b["name"]!));

      await StorageService.saveCurrenciesToVault(cleanCurrencies);

      return cleanCurrencies;
    } catch (e) {
      print("CRITICAL ERROR: Could not load local currency JSON: $e");
      return [];
    }
  }
}
