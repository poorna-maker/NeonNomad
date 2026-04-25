import 'dart:convert';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const String _keyBaseCurrency = "baseCurrency";
  static const String _vaultName = "offlineVault";
  static const String _keyCachedCurrencies = "cachedCurrencies";
  static const String _keyExchangeRate = "exchangeRate";
  static const String _keyTimestamp = "lastUpdated";
  static const String _keyLocation = "lastLocation";
  static const String _keyLiveRates = "liveRates";

  static Future<String?> getBaseCurrency() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyBaseCurrency);
  }

  static Future<void> saveBaseCurrency(String currencyCode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyBaseCurrency, currencyCode);
  }

  static Future<double> getSavedExchangeRate() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_keyExchangeRate) ?? 0.0;
  }

  static Future<void> saveExchangeRate(double rate) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keyExchangeRate, rate);
  }

  static Future<String> getTimestamp() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyTimestamp) ?? "Unknown time";
  }

  static Future<void> saveTimestamp(String time) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyTimestamp, time);
  }

  static Future<void> saveCurrenciesToVault(
    List<Map<String, String>> data,
  ) async {
    var box = Hive.box(_vaultName);
    String jsonString = jsonEncode(data);
    box.put(_keyCachedCurrencies, jsonString);
  }

  static List<Map<String, String>>? getSavedCurrenciesVault() {
    var box = Hive.box(_vaultName);
    String? jsonString = box.get(_keyCachedCurrencies);

    if (jsonString != null) {
      List<dynamic> decoded = jsonDecode(jsonString);
      return decoded.map((item) => Map<String, String>.from(item)).toList();
    }

    return null;
  }

  static Future<String> getSavedLocation() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyLocation) ?? "LOCATION UNKNOWN";
  }

  static Future<void> saveLocation(String locationStr) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLocation, locationStr);
  }

  static Future<Map<String, double>?> getAllLiveRates() async {
    final prefs = await SharedPreferences.getInstance();
    final String? jsonString = prefs.getString(_keyLiveRates);

    if (jsonString != null) {
      final Map<String, dynamic> decoded = jsonDecode(jsonString);
      return decoded.map((key, value) => MapEntry(key, (value as num).toDouble()));
    }

    return null;
  }

  static Future<void> saveAllLiveRates(Map<String, double> allLiveRates) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = jsonEncode(allLiveRates);
    await prefs.setString(_keyLiveRates, jsonString);
  }

  static Future<void> saveCountryUI(
    Map<String, dynamic> primaryMoney,
    List<Map<String, String>> secondaryNodes,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('primaryMoney', jsonEncode(primaryMoney));
    await prefs.setString('secondaryNodes', jsonEncode(secondaryNodes));
  }

  static Future<Map<String, String>?> getPrimaryMoney() async {
    final prefs = await SharedPreferences.getInstance();
    final String? jsonString = prefs.getString('primaryMoney');
    if (jsonString != null) {
      return Map<String, String>.from(jsonDecode(jsonString));
    }
    return null;
  }

  static Future<List<Map<String, String>>?> getSecondaryNodes() async {
    final prefs = await SharedPreferences.getInstance();
    final String? jsonString = prefs.getString('secondaryNodes');
    if (jsonString != null) {
      List<dynamic> decodedList = jsonDecode(jsonString);
      return decodedList.map((item) => Map<String, String>.from(item)).toList();
    }
    return null;
  }
}
