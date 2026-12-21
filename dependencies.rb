# frozen_string_literal: true

# The gem's dependencies and the repo's toolchain, for d3mlabs' dev tool:
# the Ruby pin is provisioned (shadowenv) for `dev` commands; the gem rows
# are rendered into rspock.gemspec's `# dev:dependencies` region (the
# `runtime` group, which the rspock target consumes) and the Gemfile
# (every other group), and locked into Gemfile.lock. Contributors without
# dev use the committed renders and .ruby-version.
require "dev/deps"

Dev::Deps.define do
  ruby "4.0.6", tap: "d3mlabs/d3mlabs"

  # What the gem runs on. parser and unparser are used only through
  # ast_transform, which owns their floors.
  group :runtime do
    gem "ast_transform", "^3.0"
    gem "minitest", "^5.0"
    gem "mocha", ">=1.0"
  end

  group :test do
    gem "minitest-reporters", "^1.4"
    gem "rake", "^13.0"
    gem "simplecov", "^0.22"
    gem "simplecov-lcov", "^0.9"
  end

  group :style do
    gem "rubocop-shopify", "^3.0", require: false
  end

  # bin/console
  group :console do
    gem "pry", ">=0.14"
    gem "pry-byebug", "^3.9"
  end
end
