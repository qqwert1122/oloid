import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../tokens/colors.dart';
import '../tokens/typography.dart';
import 'surfaces.dart';

/// 설정 화면마다 들어가는 항목 묶음: 사용 통계, 별점, 문의하기, 이용약관,
/// 개인정보처리방침, 버전.
///
/// 콜백을 주지 않은 항목은 그리지 않는다. 버전은 늘 맨 아래에 나온다.
///
/// ```dart
/// OloidAppInfoSection(
///   analyticsEnabled: analytics.consented,
///   onAnalyticsChanged: analytics.setConsent,
///   onReview: review.openStoreListing,
///   onContact: openContact,
///   onTerms: () => openTerms(context),
///   onPrivacy: () => openPrivacy(context),
/// )
/// ```
class OloidAppInfoSection extends StatelessWidget {
  const OloidAppInfoSection({
    super.key,
    this.analyticsEnabled = false,
    this.onAnalyticsChanged,
    this.onReview,
    this.onContact,
    this.onTerms,
    this.onPrivacy,
    this.extra = const [],
    this.labels = const OloidAppInfoLabels(),
  });

  /// 사용 통계 수집에 동의했는지.
  final bool analyticsEnabled;
  final ValueChanged<bool>? onAnalyticsChanged;
  final VoidCallback? onReview;
  final VoidCallback? onContact;
  final VoidCallback? onTerms;
  final VoidCallback? onPrivacy;

  /// 버전 바로 위에 더 넣을 항목. 예: 오픈소스 라이선스.
  final List<Widget> extra;
  final OloidAppInfoLabels labels;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OloidSectionHeader(labels.section),
        if (onAnalyticsChanged != null)
          OloidSettingRow(
            icon: FontAwesomeIcons.chartSimple,
            title: labels.analytics,
            subtitle: labels.analyticsDescription,
            trailing: Switch.adaptive(
              value: analyticsEnabled,
              onChanged: onAnalyticsChanged,
            ),
          ),
        for (final (icon, title, onTap) in [
          (FontAwesomeIcons.star, labels.review, onReview),
          (FontAwesomeIcons.message, labels.contact, onContact),
          (FontAwesomeIcons.fileLines, labels.terms, onTerms),
          (FontAwesomeIcons.shieldHalved, labels.privacy, onPrivacy),
        ])
          if (onTap != null)
            OloidSettingRow(icon: icon, title: title, onTap: onTap),
        ...extra,
        OloidVersionRow(title: labels.version),
      ],
    );
  }
}

/// [OloidAppInfoSection]의 문구. 여러 언어를 쓰는 앱은 번역해서 넘긴다.
class OloidAppInfoLabels {
  const OloidAppInfoLabels({
    this.section = '앱 정보',
    this.analytics = '사용 통계 보내기',
    this.analyticsDescription = '기록한 내용은 보내지 않아요',
    this.review = '별점 5점 남기기',
    this.contact = '문의하기',
    this.terms = '이용약관',
    this.privacy = '개인정보처리방침',
    this.version = '버전',
  });

  final String section;
  final String analytics;

  /// 앱이 실제로 하는 일과 다르면 바꾼다. null이면 그리지 않는다.
  final String? analyticsDescription;
  final String review;
  final String contact;
  final String terms;
  final String privacy;
  final String version;
}

/// 설치된 앱의 버전. 빌드할 때 `pubspec.yaml`의 `version`이 앱에 들어가므로,
/// 버전을 올려 배포하면 따로 고치지 않아도 바뀐다.
class OloidVersionRow extends StatefulWidget {
  const OloidVersionRow({
    super.key,
    this.title = '버전',
    this.icon = FontAwesomeIcons.circleInfo,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  });

  final String title;
  final FaIconData? icon;
  final EdgeInsetsGeometry padding;

  @override
  State<OloidVersionRow> createState() => _OloidVersionRowState();
}

class _OloidVersionRowState extends State<OloidVersionRow> {
  /// 읽지 못하면 틀린 번호 대신 빈칸으로 둔다.
  String _version = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) setState(() => _version = info.version);
    } catch (error) {
      debugPrint('앱 버전을 읽지 못했습니다: $error');
    }
  }

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: OloidSettingRow(
      icon: widget.icon,
      title: widget.title,
      padding: widget.padding,
      trailing: Text(
        _version,
        style: OloidTypography.body.copyWith(
          color: OloidColors.of(context).textSecondary,
        ),
      ),
    ),
  );
}
