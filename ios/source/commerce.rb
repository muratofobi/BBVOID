require 'xcodeproj'
dir = ARGV.fetch(0)
project = Xcodeproj::Project.open(File.join(dir, 'BBVOID.xcodeproj'))
target = project.targets.find { |t| t.product_type == 'com.apple.product-type.application' } or abort 'Missing app target'
file = project.main_group.new_file('Commerce.swift')
target.source_build_phase.add_file_reference(file)
target.build_configurations.each do |config|
  if config.name == 'Debug'
    flags = config.build_settings['SWIFT_ACTIVE_COMPILATION_CONDITIONS'] || '$(inherited)'
    config.build_settings['SWIFT_ACTIVE_COMPILATION_CONDITIONS'] = [*flags, 'DEBUG'].join(' ')
  end
  config.build_settings['SWIFT_VERSION'] = '5.0'
  config.build_settings['ALWAYS_EMBED_SWIFT_STANDARD_LIBRARIES'] = 'YES'
  config.build_settings['CLANG_ENABLE_MODULES'] = 'YES'
  flags = config.build_settings['OTHER_LDFLAGS'] || '$(inherited)'
  config.build_settings['OTHER_LDFLAGS'] = flags.is_a?(Array) ? (flags | ['-ObjC']) : "#{flags} -ObjC"
end
objects = Xcodeproj::Project::Object
strings = project.objects.grep(objects::PBXVariantGroup).find { |group| group.name == 'InfoPlist.strings' }
unless strings
  strings = project.new(objects::PBXVariantGroup)
  strings.name = 'InfoPlist.strings'
  project.main_group.children << strings
  target.resources_build_phase.add_file_reference(strings)
end
project.root_object.known_regions |= %w[en tr]
%w[en tr].each do |language|
  next if strings.children.any? { |child| child.name == language }
  ref = project.new(objects::PBXFileReference)
  ref.name = language
  ref.path = "BBVOID/#{language}.lproj/InfoPlist.strings"
  ref.source_tree = 'SOURCE_ROOT'
  ref.last_known_file_type = 'text.plist.strings'
  strings.children << ref
end
{'google-mobile-ads' => ['GoogleMobileAds','12.14.0'],
 'google-user-messaging-platform' => ['GoogleUserMessagingPlatform','3.1.0']}.each do |repo, (name, version)|
  package = project.new(objects::XCRemoteSwiftPackageReference)
  package.repositoryURL = "https://github.com/googleads/swift-package-manager-#{repo}.git"
  package.requirement = {'kind'=>'exactVersion','version'=>version}
  project.root_object.package_references << package
  dep = project.new(objects::XCSwiftPackageProductDependency)
  dep.package = package
  dep.product_name = name
  target.package_product_dependencies << dep
  link = project.new(objects::PBXBuildFile)
  link.product_ref = dep
  target.frameworks_build_phase.files << link
end
project.save
