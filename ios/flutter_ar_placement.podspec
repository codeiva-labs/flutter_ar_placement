#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint flutter_ar_placement.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'flutter_ar_placement'
  s.version          = '0.3.0'
  s.summary          = 'In-app AR placement plugin: load a local GLB and place it on a detected plane.'
  s.description      = <<-DESC
In-app AR placement plugin: load a local GLB and place it on a detected plane.
                       DESC
  s.homepage         = 'https://github.com/codeiva-labs/flutter-ar-placement'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Codeiva Labs' => 'labs@codeiva.dev' }
  s.source           = { :path => '.' }
  s.source_files = 'flutter_ar_placement/Sources/flutter_ar_placement/**/*'
  s.dependency 'Flutter'
  s.dependency 'GLTFSceneKit', '~> 0.3.0'
  s.frameworks = 'ARKit', 'SceneKit'
  s.platform = :ios, '15.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.0'

  # If your plugin requires a privacy manifest, for example if it uses any
  # required reason APIs, update the PrivacyInfo.xcprivacy file to describe your
  # plugin's privacy impact, and then uncomment this line. For more information,
  # see https://developer.apple.com/documentation/bundleresources/privacy_manifest_files
  # s.resource_bundles = {'flutter_ar_placement_privacy' => ['flutter_ar_placement/Sources/flutter_ar_placement/PrivacyInfo.xcprivacy']}
end
