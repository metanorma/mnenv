# frozen_string_literal: true

RSpec.describe Mnenv::BinaryCommand do
  let(:data_dir) { Dir.mktmpdir }
  let(:repository) { Mnenv::BinaryRepository.new }
  let(:versions_file) { File.join(data_dir, 'binary', 'versions.yaml') }
  let(:command_class) do
    releases = packed_releases
    store = repository
    fixture_fetcher = Class.new(Mnenv::Binary::Fetcher) do
      define_method(:fetch_all) { versions_from(releases) }
    end
    Class.new(described_class) do
      no_commands do
        define_method(:build_fetcher) { fixture_fetcher.new(repository: store) }
      end
      private :build_fetcher
    end
  end

  before do
    Mnenv::Cli.data_dir = data_dir
  end

  after do
    Mnenv::Cli.data_dir = nil
    FileUtils.rm_rf(data_dir)
  end

  describe '#refresh' do
    it 'adds the releases the directory lacks, with their platforms' do
      repository.save(Mnenv::BinaryVersion.new(version: '1.19.0', tag_name: 'v1.19.0', platforms: []))

      expect { command_class.new.refresh }.to output("Added 1 new Binary versions\n").to_stdout

      written = YAML.safe_load(File.read(versions_file), permitted_classes: [Symbol, Time, Date])
      expect(written['metadata']).to include('count' => 2, 'latest_version' => '1.19.1')
      expect(written['versions'].last['platforms'].size).to eq(11)
    end

    it 'says so when the directory holds every release' do
      command_class.new.revamp

      expect { command_class.new.refresh }.to output("No new Binary versions found\n").to_stdout
    end
  end

  describe '#list' do
    it 'prints one line per version with its publication date' do
      command_class.new.revamp

      expect { command_class.new.list }.to output(
        "Binary (packed-metanorma) versions (2):\n  1.19.0 (2026-12-05)\n  1.19.1 (2026-12-06)\n"
      ).to_stdout
    end
  end
end
