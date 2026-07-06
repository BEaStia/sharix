#!/usr/bin/env ruby
# frozen_string_literal: true

require "cgi"
require "optparse"
require "pathname"

module DocsAudit
  PHASES = %w[implementation verification review remediation publication].freeze
  STATUSES = %w[todo in-progress ready-for-release cancelled].freeze
  REQUIRED_TASK_FIELDS = %w[id title status phase owner created_at last_activity_at blocked].freeze
  NULL_VALUES = [nil, "", "null", "none", "~"].freeze
  IGNORED_DIRECTORIES = %w[.git node_modules vendor].freeze
  LINK_PATTERN = /(?<!!)\[[^\]]+\]\(([^)]+)\)/

  module_function

  def parse_frontmatter(path)
    lines = path.read.lines
    return {} unless lines.first&.strip == "---"

    lines.drop(1).each_with_object({}) do |line, metadata|
      break metadata if line.strip == "---"
      next unless line.include?(":")

      key, value = line.split(":", 2)
      metadata[key.strip] = value.strip.delete_prefix('"').delete_suffix('"').delete_prefix("'").delete_suffix("'")
    end
  end

  def markdown_links(text)
    text.scan(LINK_PATTERN).flatten.map { |link| link.split.first.to_s.delete_prefix("<").delete_suffix(">") }
  end

  def null?(value)
    NULL_VALUES.include?(value&.strip&.downcase)
  end

  def audit_repository(root)
    root = Pathname(root).expand_path
    errors = []
    task_files = root.glob(".tasks/*/*.md").reject { |path| %w[README.md template.md].include?(path.basename.to_s) }.sort

    ids = {}
    in_progress = 0

    task_files.each do |path|
      metadata = parse_frontmatter(path)
      relative = path.relative_path_from(root)
      missing = REQUIRED_TASK_FIELDS - metadata.keys
      errors << "#{relative}: missing metadata #{missing.join(', ')}" unless missing.empty?

      task_id = metadata["id"]
      if task_id && ids.key?(task_id)
        errors << "#{relative}: duplicate id #{task_id} (also #{ids.fetch(task_id).relative_path_from(root)})"
      elsif task_id
        ids[task_id] = path
      end

      status = path.parent.basename.to_s
      errors << "#{relative}: status #{metadata['status'].inspect} does not match directory #{status.inspect}" if STATUSES.include?(status) && metadata["status"] != status
      in_progress += 1 if status == "in-progress"
      errors << "#{relative}: invalid phase #{metadata['phase'].inspect}" unless PHASES.include?(metadata["phase"])

      if metadata.fetch("blocked", "false").downcase == "true" && null?(metadata["unblock_action"])
        errors << "#{relative}: blocked task requires unblock_action"
      end
    end

    errors << "WIP limit exceeded: #{in_progress} tasks in progress, maximum is 1" if in_progress > 1

    markdown_files = Dir.glob(root.join("**/*.md"), File::FNM_DOTMATCH).map { |path| Pathname(path) }.sort
    markdown_files.each do |path|
      next if (path.each_filename.to_a & IGNORED_DIRECTORIES).any?

      markdown_links(path.read).each do |link|
        next if link.start_with?("http://", "https://", "mailto:", "#")

        target_text = CGI.unescape(link.split("#", 2).first.to_s)
        next if target_text.empty?

        target = path.parent.join(target_text).cleanpath
        errors << "#{path.relative_path_from(root)}: broken link #{link}" unless target.exist?
      end
    end

    errors
  end
end

if $PROGRAM_NAME == __FILE__
  parser = OptionParser.new do |opts|
    opts.banner = "Usage: ruby scripts/check_docs.rb [--all] [files...]"
    opts.on("--all", "Audit the complete repository")
  end
  parser.parse!(ARGV)

  errors = DocsAudit.audit_repository(Pathname.pwd)
  if errors.empty?
    puts "Documentation audit passed"
    exit 0
  end

  puts "Documentation audit failed:"
  errors.each { |error| puts "- #{error}" }
  exit 1
end
