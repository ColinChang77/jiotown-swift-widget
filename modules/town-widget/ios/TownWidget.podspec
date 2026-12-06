Pod::Spec.new do |s|
  s.name = 'TownWidget'
  s.version = '1.0.0'
  s.summary = 'Shares the current town with a WidgetKit extension.'
  s.description = s.summary
  s.author = 'JioTown'
  s.homepage = 'https://jiotown.app'
  s.platforms = { :ios => '16.4' }
  s.swift_version = '5.9'
  s.source = { git: '' }
  s.static_framework = true
  s.dependency 'ExpoModulesCore'
  s.source_files = '**/*.swift'
end
