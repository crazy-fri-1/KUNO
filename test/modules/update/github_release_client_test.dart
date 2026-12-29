import 'package:flutter_test/flutter_test.dart';
import 'package:md3music/modules/update/github_release_client.dart';
import 'package:md3music/modules/update/release_info.dart';
import 'package:md3music/modules/update/update_web_links.dart';

void main() {
  test('仓库地址与更新网页入口均指向 KUNO 当前仓库', () {
    expect(GithubReleaseClient.owner, 'crazy-fri-1');
    expect(GithubReleaseClient.repo, 'KUNO');
    expect(
      GithubReleaseClient.apiLatestUri.toString(),
      'https://api.github.com/repos/crazy-fri-1/KUNO/releases/latest',
    );
    expect(
      GithubReleaseClient.htmlLatestUri.toString(),
      'https://github.com/crazy-fri-1/KUNO/releases/latest',
    );
    expect(GithubReleaseClient.userAgent, 'KUNO');
    expect(updateProjectUrl, 'https://github.com/crazy-fri-1/KUNO');
    expect(
      updateOfficialWebsiteUrl,
      'https://github.com/crazy-fri-1/KUNO/releases',
    );
  });

  group('parseTagFromRedirectLocation', () {
    test('标准 Location 解析出 tag', () {
      expect(
        parseTagFromRedirectLocation(
          'https://github.com/crazy-fri-1/KUNO/releases/tag/v5.6.5',
        ),
        'v5.6.5',
      );
    });

    test('容忍查询串与锚点', () {
      expect(
        parseTagFromRedirectLocation(
          'https://github.com/crazy-fri-1/KUNO/releases/tag/v5.6.5?x=1',
        ),
        'v5.6.5',
      );
    });

    test('无 tag 段或空值返回 null', () {
      expect(parseTagFromRedirectLocation(null), isNull);
      expect(parseTagFromRedirectLocation(''), isNull);
      expect(
        parseTagFromRedirectLocation(
          'https://github.com/crazy-fri-1/KUNO/releases',
        ),
        isNull,
      );
      expect(
        parseTagFromRedirectLocation(
          'https://github.com/crazy-fri-1/KUNO/releases/tag/',
        ),
        isNull,
      );
    });
  });

  group('ReleaseInfo.fromTag', () {
    test('剥离 v 前缀得到展示版本号', () {
      final info = ReleaseInfo.fromTag(
        tagName: 'v5.6.5',
        htmlUrl: 'https://github.com/crazy-fri-1/KUNO/releases/tag/v5.6.5',
      );
      expect(info.tagName, 'v5.6.5');
      expect(info.version, '5.6.5');
    });

    test('无 v 前缀时原样保留', () {
      final info = ReleaseInfo.fromTag(
        tagName: '5.6.5',
        htmlUrl: 'https://example.com',
      );
      expect(info.version, '5.6.5');
    });
  });
}
