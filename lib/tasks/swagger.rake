# frozen_string_literal: true

namespace :swagger do
  desc 'Compile all Swagger files into a single OpenAPI specification'
  task compile: :environment do
    require 'yaml'
    require 'json'

    # Load the base OpenAPI specification
    base_spec = YAML.load_file(Rails.root.join('swagger/openapi.yaml'))

    # Load all schema files
    schema_dir = Rails.root.join('swagger/components/schemas')
    Dir.glob(File.join(schema_dir, '*.yaml')).each do |file|
      schema_name = File.basename(file, '.yaml')
      schema_content = YAML.load_file(file)
      base_spec['components']['schemas'][schema_name] = schema_content
    end

    # Load all header files
    header_dir = Rails.root.join('swagger/components/headers')
    if Dir.exist?(header_dir)
      base_spec['components']['headers'] ||= {}
      Dir.glob(File.join(header_dir, '*.yaml')).each do |file|
        header_name = File.basename(file, '.yaml')
        header_content = YAML.load_file(file)
        base_spec['components']['headers'][header_name] = header_content
      end
    end

    # Load all response files
    response_dir = Rails.root.join('swagger/components/responses')
    if Dir.exist?(response_dir)
      base_spec['components']['responses'] ||= {}
      Dir.glob(File.join(response_dir, '*.yaml')).each do |file|
        response_name = File.basename(file, '.yaml')
        response_content = YAML.load_file(file)
        base_spec['components']['responses'][response_name] = response_content
      end
    end

    # Only resolve and inline the paths listed in the base spec
    base_paths = base_spec['paths'] || {}
    resolved_paths = {}

    base_paths.each do |path, path_value|
      if path_value.is_a?(Hash) && path_value['$ref']
        # Resolve the referenced file and inline its content
        ref_path = path_value['$ref']
        full_path = Rails.root.join('swagger', ref_path)
        raise "Referenced path file not found: #{full_path}" unless File.exist?(full_path)

        referenced_content = YAML.load_file(full_path)
        resolved_paths[path] = resolve_refs(referenced_content, File.dirname(full_path))
      else
        # Inline path definition (not a $ref)
        resolved_paths[path] = resolve_refs(path_value, Rails.root.join('swagger'))
      end
    end

    base_spec['paths'] = resolved_paths

    # Resolve refs in components (headers, responses, etc.)
    base_spec['components'] = resolve_refs(base_spec['components'], Rails.root.join('swagger')) if base_spec['components']

    # Write the compiled specification (JSON)
    output_json = Rails.root.join('swagger/compiled/openapi.json')
    FileUtils.mkdir_p(File.dirname(output_json))
    File.write(output_json, JSON.pretty_generate(base_spec))

    # Write the compiled specification (YAML)
    output_yaml = Rails.root.join('swagger/compiled/openapi.yaml')
    File.write(output_yaml, base_spec.to_yaml)

    puts "OpenAPI specification compiled to:"
    puts "  - #{output_json}"
    puts "  - #{output_yaml}"
  end

  desc 'Install npm dependencies for API documentation'
  task install_deps: :environment do
    Dir.chdir(Rails.root.join('swagger')) do
      system('npm install')
    end
  end

  desc 'Serve API documentation'
  task serve: :compile do
    Dir.chdir(Rails.root.join('swagger')) do
      system('npm run docs:serve')
    end
  end

  desc 'Validate API documentation'
  task validate: :compile do
    Dir.chdir(Rails.root.join('swagger')) do
      system('npm run docs:validate')
    end
  end

  desc 'Lint API documentation'
  task lint: :compile do
    Dir.chdir(Rails.root.join('swagger')) do
      system('npm run docs:lint')
    end
  end

  desc 'Build static API documentation'
  task build: :compile do
    Dir.chdir(Rails.root.join('swagger')) do
      system('npm run docs:build')
    end
  end

  desc 'Preview API documentation'
  task preview: :compile do
    Dir.chdir(Rails.root.join('swagger')) do
      system('npm run docs:preview')
    end
  end
end

# Helper method to recursively resolve $ref references
def resolve_refs(content, current_dir)
  case content
  when Hash
    if content.key?('$ref')
      ref_path = content['$ref']
      if ref_path.include?('/components/schemas/')
        # Schema reference - convert to internal ref
        schema_name = File.basename(ref_path, '.yaml')
        { '$ref' => "#/components/schemas/#{schema_name}" }
      elsif ref_path.include?('/components/headers/')
        # Header reference
        header_name = File.basename(ref_path, '.yaml')
        { '$ref' => "#/components/headers/#{header_name}" }
      elsif ref_path.include?('/components/responses/')
        # Response reference
        response_name = File.basename(ref_path, '.yaml')
        { '$ref' => "#/components/responses/#{response_name}" }
      elsif ref_path.start_with?('./') || ref_path.start_with?('../')
        # Relative path reference
        full_path = File.expand_path(ref_path, current_dir)
        raise "Referenced file not found: #{full_path}" unless File.exist?(full_path)

        referenced_content = YAML.load_file(full_path)
        resolve_refs(referenced_content, File.dirname(full_path))
      elsif ref_path.start_with?('#/')
        # Already an internal reference, keep as is
        content
      else
        # Unknown $ref, return as is
        content
      end
    else
      # Recursively resolve refs in nested hashes
      content.transform_values { |v| resolve_refs(v, current_dir) }
    end
  when Array
    # Recursively resolve refs in arrays
    content.map { |item| resolve_refs(item, current_dir) }
  else
    content
  end
end
