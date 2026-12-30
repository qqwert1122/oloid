Pod::Spec.new do |s|
  s.name             = 'oloid'
  s.version          = '0.8.1'
  s.summary          = 'LuceForge 앱 공용 Flutter 디자인 시스템'
  s.homepage         = 'https://github.com/qqwert1122/oloid'
  s.license          = { :file => '../LICENSE' }
  s.author           = 'LuceForge'
  s.source           = { :path => '.' }
  s.source_files     = 'oloid/Sources/oloid/**/*.swift'
  s.dependency 'Flutter'
  s.platform         = :ios, '13.0'
  s.swift_version    = '5.0'
end
