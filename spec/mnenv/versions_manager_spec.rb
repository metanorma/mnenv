# frozen_string_literal: true

RSpec.describe Mnenv::VersionsManager do
  describe '#update_clone' do
    let(:root) { Dir.mktmpdir }
    let(:remote) { File.join(root, 'remote.git') }
    let(:work) { File.join(root, 'work') }
    let(:mnenv_dir) { File.join(root, 'mnenv') }
    let(:manager) { described_class.new(mnenv_dir: mnenv_dir) }

    def git(arguments, chdir: nil)
      options = { exception: true, out: File::NULL, err: File::NULL }
      options[:chdir] = chdir if chdir
      system('git', *arguments, **options)
    end

    before do
      git(['init', '--bare', remote])
      git(['init', '-b', 'main', work])
      git(['config', 'user.email', 'mnenv-spec@example.com'], chdir: work)
      git(['config', 'user.name', 'mnenv spec'], chdir: work)
      FileUtils.mkdir_p(File.join(work, 'data'))
      File.write(File.join(work, 'data', 'versions.yaml'), "---\n")
      git(['add', '.'], chdir: work)
      git(['commit', '-m', 'the data'], chdir: work)
      git(['push', remote, 'main'], chdir: work)

      FileUtils.mkdir_p(mnenv_dir)
      git(['clone', remote, described_class::VERSIONS_DIR], chdir: mnenv_dir)
    end

    after do
      FileUtils.rm_rf(root)
    end

    it 'fetches the origin and resets the clone to its branch with the git gem as it stands' do
      expect { manager.update_clone }.not_to raise_error

      expect(File.exist?(File.join(manager.versions_path, '.mnenv_last_update'))).to be(true)
    end

    it 'brings a change the origin received after the clone' do
      File.write(File.join(work, 'data', 'versions.yaml'), "---\nmetadata: {}\n")
      git(['commit', '-am', 'a change'], chdir: work)
      git(['push', remote, 'main'], chdir: work)

      manager.update_clone

      expect(File.read(File.join(manager.data_path, 'versions.yaml'))).to eq("---\nmetadata: {}\n")
    end
  end
end
