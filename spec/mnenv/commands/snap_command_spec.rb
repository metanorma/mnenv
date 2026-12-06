# frozen_string_literal: true

RSpec.describe Mnenv::SnapCommand do
  describe '#refresh' do
    let(:data_dir) { Dir.mktmpdir }
    let(:repository) { Mnenv::SnapRepository.new(data_dir: data_dir) }
    let(:versions_file) { File.join(data_dir, 'versions.yaml') }
    let(:remote_versions) do
      [
        Mnenv::SnapVersion.new(version: '1.19.0',
                               channels: [Mnenv::SnapChannel.new(name: 'stable',
                                                                 revision: 100, arch: 'amd64')]),
        Mnenv::SnapVersion.new(version: '1.19.1',
                               channels: [Mnenv::SnapChannel.new(name: 'stable',
                                                                 revision: 101, arch: 'amd64')])
      ]
    end
    let(:command_class) do
      versions = remote_versions
      store = repository
      fixture_fetcher = Class.new(Mnenv::Snap::Fetcher) do
        define_method(:fetch_all) { versions }
      end
      Class.new(described_class) do
        no_commands do
          define_method(:build_fetcher) { fixture_fetcher.new(repository: store) }
        end
        private :build_fetcher
      end
    end

    before do
      File.write(versions_file, {
        'metadata' => { 'source' => 'snap', 'count' => 1, 'latest_version' => '1.19.0' },
        'versions' => [{ 'version' => '1.19.0',
                         'channels' => [{ 'name' => 'stable', 'revision' => 100, 'arch' => 'amd64' }] }]
      }.to_yaml)
    end

    after do
      FileUtils.rm_rf(data_dir)
    end

    it 'adds the versions the snapshot lacks to the repository, and keeps the ones it holds' do
      expect { command_class.new.refresh }.to output("Added 1 new Snap versions\n").to_stdout

      written = YAML.safe_load(File.read(versions_file), permitted_classes: [Symbol, Time, Date])
      expect(written['metadata']).to include('count' => 2, 'latest_version' => '1.19.1')
      expect(written['versions'].map { |version| version['version'] }).to eq(%w[1.19.0 1.19.1])
      expect(written['versions'].last['channels']).to include(hash_including('name' => 'stable', 'revision' => 101))
    end

    it 'says so when the snapshot holds every version' do
      command_class.new.refresh

      expect { command_class.new.refresh }.to output("No new Snap versions found\n").to_stdout
    end
  end
end
