# One-off: adds the WeekwheelWidget WidgetKit extension target to Runner.xcodeproj (idempotent).
# GEM_HOME=/Volumes/MacSSD/Developer/gems ruby tools/add_ios_widget.rb
require 'xcodeproj'
path = File.expand_path('../ios/Runner.xcodeproj', __dir__)
proj = Xcodeproj::Project.open(path)
runner = proj.targets.find { |t| t.name == 'Runner' }
abort 'already added' if proj.targets.any? { |t| t.name == 'WeekwheelWidget' }
ext = proj.new_target(:app_extension, 'WeekwheelWidget', :ios, '17.0', nil, :swift)
grp = proj.main_group.new_group('WeekwheelWidget', 'WeekwheelWidget')
src = grp.new_file('WeekwheelWidget.swift')
grp.new_file('Info.plist')
grp.new_file('WeekwheelWidget.entitlements')
ext.add_file_references([src])
%w[WidgetKit SwiftUI].each { |f| ext.add_system_framework(f) }
ext.build_configurations.each do |c|
  s = c.build_settings
  s['PRODUCT_BUNDLE_IDENTIFIER'] = 'com.benahmetcelik.weekwheel.widget'
  s['INFOPLIST_FILE'] = 'WeekwheelWidget/Info.plist'
  s['CODE_SIGN_ENTITLEMENTS'] = 'WeekwheelWidget/WeekwheelWidget.entitlements'
  s['DEVELOPMENT_TEAM'] = '25TA6879NG'
  s['CODE_SIGN_STYLE'] = 'Automatic'
  s['SWIFT_VERSION'] = '5.0'
  s['TARGETED_DEVICE_FAMILY'] = '1,2'
  s['IPHONEOS_DEPLOYMENT_TARGET'] = '17.0'
  s['SKIP_INSTALL'] = 'YES'
  s['PRODUCT_NAME'] = '$(TARGET_NAME)'
  s['GENERATE_INFOPLIST_FILE'] = 'NO'
  s['MARKETING_VERSION'] = '$(FLUTTER_BUILD_NAME)'
  s['CURRENT_PROJECT_VERSION'] = '$(FLUTTER_BUILD_NUMBER)'
  s['LD_RUNPATH_SEARCH_PATHS'] = '$(inherited) @executable_path/Frameworks @executable_path/../../Frameworks'
  # Flutter's per-config xcconfig gives FLUTTER_BUILD_NAME/NUMBER.
  rc = runner.build_configurations.find { |r| r.name == c.name }
  c.base_configuration_reference = rc.base_configuration_reference if rc
end
runner.build_configurations.each { |c| c.build_settings['CODE_SIGN_ENTITLEMENTS'] = 'Runner/Runner.entitlements' }
proj.main_group.find_subpath('Runner', false)&.new_file('Runner.entitlements') rescue nil
# Embed extension in the app, before Flutter's "Thin Binary" phase to avoid a build cycle.
embed = runner.new_copy_files_build_phase('Embed Foundation Extensions')
embed.symbol_dst_subfolder_spec = :plug_ins
bf = embed.add_file_reference(ext.product_reference, true)
bf.settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }
thin = runner.build_phases.find { |p| p.respond_to?(:name) && p.name == 'Thin Binary' }
if thin
  runner.build_phases.delete(embed)
  runner.build_phases.insert(runner.build_phases.index(thin), embed)
end
runner.add_dependency(ext)
proj.save
puts 'ok'
