import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:dio/dio.dart';
import 'package:cafe_date_mobile/features/profile/data/profile_draft_repository.dart';
import 'package:cafe_date_mobile/shared/presentation/widgets/setup_wizard.dart';
import 'package:cafe_date_mobile/features/profile/presentation/widgets/profile_question_pages.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Draft survives reopening and offline mode without crossing accounts',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      final dio = Dio();
      Map<String, dynamic>? remote;
      bool offline = false;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            if (offline) {
              handler.reject(
                DioException.connectionError(
                  requestOptions: request,
                  reason: 'offline',
                ),
              );
              return;
            }
            if (request.method == 'PUT') {
              remote = {
                ...(request.data as Map).cast<String, dynamic>(),
                'updatedAt': DateTime.now().toUtc().toIso8601String(),
              };
              handler.resolve(
                Response(requestOptions: request, statusCode: 204),
              );
            } else if (remote != null) {
              handler.resolve(
                Response(
                  requestOptions: request,
                  statusCode: 200,
                  data: remote,
                ),
              );
            } else {
              handler.reject(
                DioException.badResponse(
                  statusCode: 404,
                  requestOptions: request,
                  response: Response(requestOptions: request, statusCode: 404),
                ),
              );
            }
          },
        ),
      );
      const storage = FlutterSecureStorage();
      final first = ProfileDraftRepository(dio, storage, 'first');
      final value = first.snapshot({
        'firstName': 'Saved',
        'gender': 1,
        'selectionPublicIds': {
          'Interests': ['id'],
        },
      }, 12);
      await first.flush(value);
      final reopened = ProfileDraftRepository(dio, storage, 'first');
      expect((await reopened.load())?['step'], 12);
      offline = true;
      expect((await reopened.load())?['data']['firstName'], 'Saved');
      await expectLater(
        ProfileDraftRepository(dio, storage, 'other').load(),
        throwsA(isA<DioException>()),
      );
      await reopened.clear();
      expect(await storage.read(key: 'profile-draft-v1:first'), isNull);
      reopened.close();
      offline = false;
      remote = null;
      await reopened.saveRemote(value);
      expect(remote, isNull);
    },
  );
  testWidgets('Wizard resumes from the saved question and allows going back', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SetupWizard(
            initialStep: 1,
            onSave: () async {},
            steps: const [
              SetupStep(
                title: 'First',
                description: '',
                icon: Icons.person,
                children: [Text('First field')],
              ),
              SetupStep(
                title: 'Second',
                description: '',
                icon: Icons.person,
                children: [Text('Second field')],
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Second field'), findsOneWidget);
    expect(find.text('First field'), findsNothing);
    await tester.tap(find.text('قبلی'));
    await tester.pumpAndSettle();
    expect(find.text('First field'), findsOneWidget);
  });
  test(
    'Profile questions become separate pages with visibility beside its field',
    () {
      final sections = [5, 3, 10, 1, 4, 2, 2, 1, 1]
          .map(
            (count) => SetupStep(
              title: 'Section',
              description: '',
              icon: Icons.person,
              children: List.generate(count, (index) => Text('$index')),
            ),
          )
          .toList();
      final pages = profileQuestionPages(sections);
      expect(pages.length, 24);
      expect(pages[3].children.length, 2);
      expect(pages[7].children.length, 2);
    },
  );
}
