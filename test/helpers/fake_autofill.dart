import 'package:subrosa_app/data/services/autofill/autofill_bridge.dart';
import 'package:subrosa_app/data/services/security/platform_channel_service.dart';
import 'package:subrosa_app/domain/models/autofill/autofill_request.dart';

/// The autofill plugin: answers the request the test gives it, and records the accounts
/// the application fills with.
class FakeAutofillBridge implements AutofillBridge {
  AutofillRequest? request;
  final List<String> filledLabels = [];

  @override
  Future<AutofillRequest?> readRequest() async => request;

  @override
  Future<bool> fill({
    required String id,
    required String label,
    required String username,
    required String password,
  }) async {
    filledLabels.add(label);
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Android, reporting the certificates of the applications installed in the test.
class FakeInstalledApplications extends PlatformChannelService {
  final Map<String, Set<String>> certificates = {};

  @override
  Future<Set<String>> signingCertificatesOf(String packageName) async {
    return certificates[packageName] ?? {};
  }
}
