#!/usr/bin/env ruby
# frozen_string_literal: true

require "digest"
require "yaml"

root = File.expand_path("..", __dir__)
fixtures_dir = File.join(root, "reference-docs", "zip", "fixtures")
tests_dir = File.join(root, "tests", "zip")

errors = []
seen = Hash.new { |h, k| h[k] = [] }

Dir.glob(File.join(tests_dir, "*.yaml")).sort.each do |path|
  YAML.load_file(path).each do |case_data|
    fixture = case_data.fetch("fixture")
    fixture_path = File.join(fixtures_dir, fixture)
    errors << "#{File.basename(path)}: fixture #{fixture} missing" unless File.exist?(fixture_path)
    if File.exist?(fixture_path)
      actual = Digest::SHA256.file(fixture_path).hexdigest
      errors << "#{File.basename(path)}: fixture_sha256 mismatch" if actual != case_data.fetch("fixture_sha256")
    end
    seen[fixture] << case_data.fetch("operation")
  end
rescue StandardError => e
  errors << "#{File.basename(path)}: #{e.class}: #{e.message}"
end

seen.each do |fixture, ops|
  errors << "#{fixture}: duplicate list case" if ops.count("list") > 1
  errors << "#{fixture}: duplicate extract case" if ops.count("extract") > 1
end

(Dir.children(fixtures_dir) - seen.keys).each do |orphan|
  errors << "#{orphan}: fixture present but no test case"
end

if errors.empty?
  puts "OK: #{seen.size} fixtures covered, all checks passed"
else
  puts "FAILED: #{errors.size} problems"
  errors.each { |e| puts "  #{e}" }
  exit 1
end
