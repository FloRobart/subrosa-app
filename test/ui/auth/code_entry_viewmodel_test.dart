import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/domain/use_cases/auth/code_entry/code_entry_usecase.dart';
import 'package:subrosa_app/ui/auth/code_entry/view_models/code_entry_viewmodel.dart';

import '../../helpers/recording_sync_activation.dart';

/// Answers the code entry without the FlorAccess server.
class FakeCodeEntryUseCase implements CodeEntryUseCase {
  FakeCodeEntryUseCase({required this.acceptsCode});

  final bool acceptsCode;

  /// The codes which would have been sent to the server.
  final List<String> sentCodes = [];

  @override
  Future<bool> verifyCode(String code) async {
    sentCodes.add(code);
    return acceptsCode;
  }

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

  const typedCodes = {
    'the pairs of digits of the email': '12 34 56',
    'spaces around the code': '  123456  ',
    'tabs and line breaks': '\t123\r\n456\n',
    'the no-break spaces of an email client': '12\u00A034\u202F56',
  };

  for (final MapEntry(key: description, value: typedCode)
      in typedCodes.entries) {
    test('the code is sent without $description', () async {
      final codeEntryUseCase = FakeCodeEntryUseCase(acceptsCode: true);
      final viewModel = CodeEntryViewModel(
        codeEntryUseCase: codeEntryUseCase,
        syncActivation: RecordingSyncActivation(),
      );

      await viewModel.verifyCode(typedCode);

      expect(codeEntryUseCase.sentCodes, ['123456']);
    });
  }
}
