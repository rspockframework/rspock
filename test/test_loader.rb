# frozen_string_literal: true

require 'simplecov'
require 'simplecov-lcov'

# HTML for local browsing; one LCOV file for `dev coverage`, which reads it
# against the branch's diff (locally and in CI).
SimpleCov::Formatter::LcovFormatter.config do |c|
  c.report_with_single_file = true
  c.single_report_path = File.expand_path('../coverage/lcov.info', __dir__)
end

SimpleCov.start do
  add_filter('/test/')
  formatter SimpleCov::Formatter::MultiFormatter.new([
    SimpleCov::Formatter::HTMLFormatter,
    SimpleCov::Formatter::LcovFormatter,
  ])
end

$LOAD_PATH.unshift File.expand_path("../../lib", __FILE__)
require "rspock"

# Pry + Byebug
# NOTE: Must be loaded before ASTTransform.install, otherwise we get a bunch of require_relative errors.
# pry-byebug must be required explicitly — pry discovers plugins lazily on the first binding.pry,
# but by then ASTTransform.install has hooked into require and interferes with plugin loading.
require "pry"
require "pry-byebug"

ASTTransform.install
