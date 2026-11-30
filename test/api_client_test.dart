import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportofolio_mobile/models/skill.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';

const _skillJson = {
  'id': 1,
  'name': 'Django',
  'category': 'hard',
  'category_display': 'Hard Skill',
  'level': 3,
  'level_display': 'Advanced',
  'logo': '',
  'description': 'Web framework',
  'star_count': 4,
  'is_starred': false,
  'starred_by_names': '',
};

void main() {
  late List<http.Request> requests;

  ApiClient clientReturning(http.Response Function(http.Request) handler) {
    requests = [];
    return ApiClient(
      baseUrl: 'http://api.test',
      client: MockClient((request) async {
        requests.add(request);
        return handler(request);
      }),
    );
  }

  group('Skill model', () {
    test('fromJson maps snake_case keys and read-only fields', () {
      final skill = Skill.fromJson(_skillJson);
      expect(skill.id, 1);
      expect(skill.levelLabel, 'Advanced');
      expect(skill.categoryLabel, 'Hard Skill');
      expect(skill.starCount, 4);
    });

    test('fromJson falls back to defaults for missing optional fields', () {
      final skill = Skill.fromJson({'id': 2, 'name': 'Teamwork'});
      expect(skill.category, 'hard');
      expect(skill.level, 2);
      expect(skill.logo, '');
      expect(skill.levelLabel, 'Intermediate');
    });

    test('toJson excludes server-owned fields', () {
      final json = Skill.fromJson(_skillJson).toJson();
      expect(
        json.keys,
        unorderedEquals(['name', 'category', 'level', 'logo', 'description']),
      );
    });
  });

  group('ApiClient skills', () {
    test('getSkills sends a public GET and parses the list', () async {
      final api = clientReturning(
        (_) => http.Response(jsonEncode([_skillJson]), 200),
      );

      final skills = await api.getSkills();

      expect(skills.single.name, 'Django');
      expect(requests.single.method, 'GET');
      expect(requests.single.url.toString(), 'http://api.test/api/v1/skills/');
      expect(requests.single.headers.containsKey('Authorization'), isFalse);
    });

    test('createSkill sends the token and JSON body', () async {
      final api = clientReturning(
        (request) => http.Response(
          jsonEncode({..._skillJson, ...jsonDecode(request.body)}),
          201,
        ),
      );

      final created = await api.createSkill(
        const Skill(name: 'Flutter', level: 4),
        token: 'abc',
      );

      final request = requests.single;
      expect(request.method, 'POST');
      expect(request.headers['Authorization'], 'Token abc');
      expect(request.headers['Content-Type'], startsWith('application/json'));
      expect(jsonDecode(request.body), {
        'name': 'Flutter',
        'category': 'hard',
        'level': 4,
        'logo': '',
        'description': '',
      });
      expect(created.name, 'Flutter');
    });

    test('deleteSkill calls the detail URL with the token', () async {
      final api = clientReturning((_) => http.Response('', 204));

      await api.deleteSkill(7, token: 'abc');

      expect(requests.single.method, 'DELETE');
      expect(requests.single.url.path, '/api/v1/skills/7/');
      expect(requests.single.headers['Authorization'], 'Token abc');
    });

    test(
      'non-2xx responses throw ApiException instead of returning null',
      () async {
        final api = clientReturning(
          (_) => http.Response('{"detail": "Invalid token."}', 401),
        );

        expect(
          api.createSkill(const Skill(name: 'X'), token: 'bad'),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401),
          ),
        );
      },
    );
  });

  group('ApiException.userMessage', () {
    test('shows the first DRF validation message on 400', () {
      const error = ApiException(
        400,
        '{"name": ["Skill name cannot contain only HTML tags."]}',
      );
      expect(
        error.userMessage,
        'Data tidak valid: Skill name cannot contain only HTML tags.',
      );
    });

    test('hides raw HTML bodies from users', () {
      const error = ApiException(500, '<html>Traceback ...</html>');
      expect(error.userMessage, 'Server sedang bermasalah (status 500).');
    });
  });

  group('AuthState', () {
    test('login stores the token and logout clears it', () async {
      final api = clientReturning((request) {
        if (request.url.path.endsWith('/auth/token/')) {
          return http.Response('{"token": "abc"}', 200);
        }
        return http.Response('', 204);
      });
      final auth = AuthState(api);

      await auth.login('owner', 'secret');
      expect(auth.token, 'abc');

      await auth.logout();
      expect(auth.isLoggedIn, isFalse);
    });

    test('logout clears the session even if the server rejects it', () async {
      final api = clientReturning((_) => http.Response('', 401));
      final auth = AuthState(api, initialToken: 'expired');

      await auth.logout();

      expect(auth.isLoggedIn, isFalse);
    });
  });
}
