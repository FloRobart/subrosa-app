import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/domain/use_cases/auth/code_entry/code_entry_usecase.dart';
import 'package:subrosa_app/ui/auth/code_entry/view_models/code_entry_viewmodel.dart';

import '../../helpers/recording_sync_activation.dart';

/// Answers the code entry without the FlorAccess server.
class FakeCodeEntryUseCase implements CodeEntryUseCase {
  FakeCodeEntryUseCase({required this.acceptsCode});

  final bool acceptsCode;

  @override
  Future<bool> verifyCode(String code) async => acceptsCode;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'a confirmed code resumes the synchronisation paused while logged out',
    () async {
      final activation = RecordingSyncActivation();
      final viewModel = CodeEntryViewModel(
        codeEntryUseCase: FakeCodeEntryUseCase(acceptsCode: true),
        syncActivation: activation,
      );

      expect(await viewModel.verifyCode('123456'), isTrue);

      expect(activation.calls, ['resumeAfterLogin']);
    },
  );

  test('a wrong code resumes nothing', () async {
    final activation = RecordingSyncActivation();
    final viewModel = CodeEntryViewModel(
      codeEntryUseCase: FakeCodeEntryUseCase(acceptsCode: false),
      syncActivation: activation,
    );

    expect(await viewModel.verifyCode('000000'), isFalse);

    expect(activation.calls, isEmpty);
  });
}
