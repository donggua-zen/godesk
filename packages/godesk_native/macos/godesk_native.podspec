# SPDX-License-Identifier: GPL-3.0-only
# Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
# See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
# Third-party materials retain their own licenses. See THIRD_PARTY.md.

#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint godesk_native.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'godesk_native'
  s.version          = '0.0.1'
  s.summary          = 'Native window materials (Liquid Glass, vibrancy, Mica) and the iOS 26 tab bar for GoDesk.'
  s.description      = <<-DESC
Native window materials (Liquid Glass, vibrancy, Mica) and the iOS 26 tab bar for GoDesk.
                       DESC
  s.homepage         = 'https://github.com/dingd/godesk'
  s.license          = { :type => 'GPL-3.0-only', :file => '../LICENSE' }
  s.author           = 'pepedd864'

  s.source           = { :path => '.' }
  s.source_files = 'godesk_native/Sources/godesk_native/**/*', 'godesk_native/Sources/PairingIPC/**/*.{h,m}'

  # If your plugin requires a privacy manifest, for example if it collects user
  # data, update the PrivacyInfo.xcprivacy file to describe your plugin's
  # privacy impact, and then uncomment this line. For more information,
  # see https://developer.apple.com/documentation/bundleresources/privacy_manifest_files
  # s.resource_bundles = {'godesk_native_privacy' => ['godesk_native/Sources/godesk_native/PrivacyInfo.xcprivacy']}

  s.dependency 'FlutterMacOS'

  s.platform = :osx, '12.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
  s.swift_version = '5.9'
end
