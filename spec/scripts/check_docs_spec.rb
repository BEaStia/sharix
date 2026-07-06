# frozen_string_literal: true

require "fileutils"
require "pathname"
require "tmpdir"
require_relative "../../scripts/check_docs"

RSpec.describe DocsAudit do
  def write(root, relative_path, content)
    path = root.join(relative_path)
    FileUtils.mkdir_p(path.dirname)
    path.write(content)
  end

  def task(id:, status: "todo", phase: "implementation", blocked: false, unblock_action: nil)
    <<~MARKDOWN
      ---
      id: #{id}
      title: Example
      status: #{status}
      phase: #{phase}
      owner: project-team
      created_at: 2026-06-30
      last_activity_at: 2026-06-30
      blocked: #{blocked}
      unblock_action: #{unblock_action || 'null'}
      ---

      # #{id}
    MARKDOWN
  end

  around do |example|
    Dir.mktmpdir do |directory|
      @root = Pathname(directory)
      example.run
    end
  end

  it "accepts a valid repository" do
    write(@root, ".tasks/todo/0001-example.md", task(id: "TASK-0001"))
    write(@root, "README.md", "[Task](.tasks/todo/0001-example.md)\n")

    expect(described_class.audit_repository(@root)).to be_empty
  end

  it "detects duplicate task ids and status-directory mismatch" do
    write(@root, ".tasks/todo/0001-example.md", task(id: "TASK-0001"))
    write(@root, ".tasks/ready-for-release/0002-example.md", task(id: "TASK-0001"))

    errors = described_class.audit_repository(@root)

    expect(errors).to include(a_string_including("duplicate id TASK-0001"))
    expect(errors).to include(a_string_including("does not match directory"))
  end

  it "enforces the WIP limit" do
    write(@root, ".tasks/in-progress/0001-example.md", task(id: "TASK-0001", status: "in-progress"))
    write(@root, ".tasks/in-progress/0002-example.md", task(id: "TASK-0002", status: "in-progress"))

    expect(described_class.audit_repository(@root)).to include(a_string_including("WIP limit exceeded"))
  end

  it "requires a valid phase and an unblock action" do
    write(
      @root,
      ".tasks/in-progress/0001-example.md",
      task(id: "TASK-0001", status: "in-progress", phase: "waiting", blocked: true)
    )

    errors = described_class.audit_repository(@root)

    expect(errors).to include(a_string_including("invalid phase"))
    expect(errors).to include(a_string_including("requires unblock_action"))
  end

  it "detects broken relative markdown links" do
    write(@root, "README.md", "[Missing](docs/missing.md)\n")

    expect(described_class.audit_repository(@root)).to include("README.md: broken link docs/missing.md")
  end

  it "audits markdown inside hidden second-brain directories" do
    write(@root, ".handoff/current-state.md", "[Missing](../docs/missing.md)\n")

    expect(described_class.audit_repository(@root)).to include(
      ".handoff/current-state.md: broken link ../docs/missing.md"
    )
  end

  it "ignores generated dependency directories" do
    write(@root, "node_modules/example/README.md", "[Missing](missing.md)\n")
    write(@root, "vendor/example/README.md", "[Missing](missing.md)\n")

    expect(described_class.audit_repository(@root)).to be_empty
  end
end
