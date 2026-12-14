Pod::Spec.new do |s|
  s.name             = 'AdtelligentSwiftSDK'
  s.version          = '0.7.0'
  s.summary          = 'Adtelligent Swift SDK'
  s.description      = 'Adtelligent Swift SDK distributed as a binary XCFramework.'
  s.homepage         = 'https://github.com/Adtelligent/AdtelligentSwiftSDK'
  s.license          = { :type => 'Commercial', :file => 'LICENSE' }
  s.author           = { 'Adtelligent' => 'support@adtelligent.com' }

  s.platform         = :ios, '15.0'
  s.swift_versions   = ['5.0', '5.5', '5.7', '5.10']

  s.source           = {
    :http => "https://github.com/Adtelligent/AdtelligentSwiftSDK/releases/download/#{s.version}/AdtelligentSwiftSDK.xcframework.zip"
  }

  s.vendored_frameworks = 'AdtelligentSwiftSDK.xcframework'
  s.preserve_paths      = 'OMLICENSE'

  s.requires_arc = true
end
