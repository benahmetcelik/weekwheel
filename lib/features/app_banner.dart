import 'package:app_core/app_core.dart';
import 'package:flutter/widgets.dart';

const kAndroidBannerUnit = String.fromEnvironment('ADMOB_ANDROID_BANNER');
const kIosBannerUnit = String.fromEnvironment('ADMOB_IOS_BANNER');

/// The only banner call site: passes the release build's AdMob unit ids to app-core.
class AppBanner extends StatelessWidget {
  const AppBanner({super.key, required this.adsRemoved});
  final bool adsRemoved;

  @override
  Widget build(BuildContext context) =>
      CoreBanner(adsRemoved: adsRemoved, androidUnit: kAndroidBannerUnit, iosUnit: kIosBannerUnit);
}
