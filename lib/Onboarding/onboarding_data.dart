import 'package:flutter/material.dart';

import '../core/l10n/app_strings.dart';
import 'widgets/ai_art.dart';
import 'widgets/home_art.dart';
import 'widgets/map_art.dart';

class OnboardingPageData {
  final String titleKey;
  final String bodyKey;
  final Widget Function() art;

  const OnboardingPageData({
    required this.titleKey,
    required this.bodyKey,
    required this.art,
  });

  String get title => S.k(titleKey);
  String get body => S.k(bodyKey);
}

const List<OnboardingPageData> onboardingPages = [
  OnboardingPageData(
    titleKey: 'onb_1_title',
    bodyKey: 'onb_1_body',
    art: HomeArt.new,
  ),
  OnboardingPageData(
    titleKey: 'onb_2_title',
    bodyKey: 'onb_2_body',
    art: AiArt.new,
  ),
  OnboardingPageData(
    titleKey: 'onb_3_title',
    bodyKey: 'onb_3_body',
    art: MapArt.new,
  ),
];
