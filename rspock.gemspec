# frozen_string_literal: true

lib = File.expand_path("../lib", __FILE__)
$LOAD_PATH.unshift(lib) unless $LOAD_PATH.include?(lib)
require "rspock/version"

Gem::Specification.new do |spec|
  spec.name          = "rspock"
  spec.version       = RSpock::VERSION
  spec.authors       = ["Jean-Philippe Duchesne"]
  spec.email         = ["jpduchesne89@gmail.com"]

  spec.summary       = 'Data-driven testing framework.'
  spec.description   = spec.summary
  spec.homepage      = 'https://github.com/rspockframework/rspock'
  spec.license       = "MIT"
  # dev:files
  rules = [["lib", true], ["lib/**/*", true], ["skills", true], ["skills/**/*", true], ["LICENSE.txt", true], ["LICENSE.txt/**/*", true], ["README.md", true], ["README.md/**/*", true], ["CHANGELOG.md", true], ["CHANGELOG.md/**/*", true]]
  spec.files = Dir.glob("**/*", File::FNM_DOTMATCH, base: __dir__).select do |path|
    File.file?(File.join(__dir__, path)) &&
      rules.reduce(false) { |kept, (glob, keep)| File.fnmatch?(glob, path, File::FNM_PATHNAME | File::FNM_DOTMATCH) ? keep : kept }
  end.sort
  # dev:end
  spec.bindir        = "exe"
  spec.executables   = spec.files.grep(%r{^exe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]
  spec.required_ruby_version = '>= 3.3'

  # Runtime dependencies: the `runtime` group of dependencies.rb, rendered
  # by `dev deps update`.
  # dev:dependencies
  spec.add_dependency "ast_transform", ">= 3.0.0", "< 4.0.0"
  spec.add_dependency "minitest", ">= 5.0.0", "< 6.0.0"
  spec.add_dependency "mocha", ">= 1.0"
  # dev:end
end
