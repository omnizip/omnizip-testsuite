# frozen_string_literal: true

GEM_DIR = ENV.fetch("OMNIZIP_GEM_DIR", File.expand_path("../omnizip", __dir__))

desc "Regenerate tests/zip/*.yaml from the reference gem"
task :generate do
  sh "OMNIZIP_GEM_DIR=#{GEM_DIR} ruby #{File.join(__dir__, 'tools', 'generate.rb')}"
end

desc "Validate fixture byte-identity and coverage"
task :validate do
  sh "ruby #{File.join(__dir__, 'tools', 'validate.rb')}"
end

task default: :validate
