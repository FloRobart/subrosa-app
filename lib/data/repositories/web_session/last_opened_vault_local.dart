import 'package:shared_preferences/shared_preferences.dart';
import 'package:subrosa_app/config/shared_preferences_keys.dart';

/// The vault of the server opened last in this browser, so that the list of the vaults
/// shows it first after a reload. Only its id is kept: the vault itself never stays in
/// the browser.
class LastOpenedVaultLocal {
  const LastOpenedVaultLocal();

  Future<String?> read() async {
    final sharedPreferences = await SharedPreferences.getInstance();
    return sharedPreferences.getString(
      SharedPreferencesKeys.webLastOpenedVaultId,
    );
  }

  Future<void> save(String remoteVaultId) async {
    final sharedPreferences = await SharedPreferences.getInstance();
    await sharedPreferences.setString(
      SharedPreferencesKeys.webLastOpenedVaultId,
      remoteVaultId,
    );
  }

  Future<void> forget() async {
    final sharedPreferences = await SharedPreferences.getInstance();
    await sharedPreferences.remove(SharedPreferencesKeys.webLastOpenedVaultId);
  }
}
