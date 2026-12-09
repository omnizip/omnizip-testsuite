#!/usr/bin/env ruby
# frozen_string_literal: true

# Regenerate tests/zip/*.yaml and reference-docs/zip/fixtures from the
# omnizip reference implementation (sibling checkout).

require "digest"
require "fileutils"
require "tmpdir"
require "yaml"
require "zlib"

gem_dir = ENV.fetch("OMNIZIP_GEM_DIR", File.expand_path("../../../omnizip", __dir__))
$LOAD_PATH.unshift(File.join(gem_dir, "lib"))
require "omnizip"

root = File.expand_path("..", __dir__)
fixtures_src = File.join(gem_dir, "spec", "fixtures", "zip")
fixtures_dst = File.join(root, "reference-docs", "zip", "fixtures")
tests_dir = File.join(root, "tests", "zip")

FileUtils.mkdir_p([fixtures_dst, tests_dir])

def sha256_bytes(bytes) = Digest::SHA256.hexdigest(bytes)
def sha256_file(path) = Digest::SHA256.file(path).hexdigest

fixtures = Dir.glob(File.join(fixtures_src, "*.zip")).sort
raise "no zip fixtures at #{fixtures_src}" if fixtures.empty?

matrix = []
counter = Hash.new(0)

fixtures.each do |src|
  name = File.basename(src)
  FileUtils.cp(src, File.join(fixtures_dst, name))
  fixture_sha = sha256_file(File.join(fixtures_dst, name))
  base = File.basename(name, ".zip")

  entries = nil
  files = nil
  error = nil

  begin
    Dir.mktmpdir("ozip-ts") do |dir|
      handler = Omnizip::ArchiveHandler.for(:zip)
      reader = Omnizip::Formats::Zip::Reader.new(src)

      entries = reader.entries.map do |e|
        name_bytes = e.filename.b
        {
          "path" => e.filename.dup,
          "path_sha256" => sha256_bytes(name_bytes),
          "size" => e.uncompressed_size,
          "crc32" => format("%08x", e.crc32),
        }
      end

      handler.extract_to(src, dir, overwrite: true)
      files = Dir.glob(File.join(dir, "**", "*"))
                  .select { |p| File.file?(p) }
                  .sort.map do |p|
        rel = p.delete_prefix("#{dir}/")
        content = File.binread(p)
        {
          "path" => rel,
          "path_sha256" => sha256_bytes(rel.b),
          "size" => content.bytesize,
          "sha256" => Digest::SHA256.hexdigest(content),
        }
      end
    end
  rescue StandardError => e
    error = e
  end

  case_id_base = "zip.#{base}"

  if error
    counter["list"] += 1
    case_data = {
      "id" => format("%s.list.%04d", case_id_base, counter["list"]),
      "format" => "zip",
      "fixture" => name,
      "fixture_sha256" => fixture_sha,
      "operation" => "list",
      "expect" => { "error" => "corrupt_data" },
    }
    File.write(File.join(tests_dir, "#{base}_list.yaml"), YAML.dump([case_data]))
    matrix << { "fixture" => name, "operation" => "list", "kind" => "negative" }
    next
  end

  counter["list"] += 1
  list_case = {
    "id" => format("%s.list.%04d", case_id_base, counter["list"]),
    "format" => "zip",
    "fixture" => name,
    "fixture_sha256" => fixture_sha,
    "operation" => "list",
    "expect" => { "entries" => entries },
  }
  File.write(File.join(tests_dir, "#{base}_list.yaml"), YAML.dump([list_case]))
  matrix << { "fixture" => name, "operation" => "list", "kind" => "canonical",
              "entries" => entries.size }

  counter["extract"] += 1
  extract_case = {
    "id" => format("%s.extract.%04d", case_id_base, counter["extract"]),
    "format" => "zip",
    "fixture" => name,
    "fixture_sha256" => fixture_sha,
    "operation" => "extract",
    "expect" => { "files" => files },
  }
  File.write(File.join(tests_dir, "#{base}_extract.yaml"), YAML.dump([extract_case]))
  matrix << { "fixture" => name, "operation" => "extract", "kind" => "canonical",
              "files" => files.size }
end

File.write(File.join(root, "coverage-matrix.json"), JSON.pretty_generate(matrix))
puts "generated #{matrix.size} cases across #{fixtures.size} fixtures"
