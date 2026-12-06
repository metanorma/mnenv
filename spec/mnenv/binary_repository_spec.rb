# frozen_string_literal: true

RSpec.describe Mnenv::BinaryRepository do
  let(:data_dir) { Dir.mktmpdir }
  let(:repository) { described_class.new(data_dir: data_dir) }
  let(:released) { Mnenv::Binary::Fetcher.new(repository: repository).versions_from(packed_releases) }

  after do
    FileUtils.rm_rf(data_dir)
  end

  describe 'a directory that holds the releases' do
    before do
      repository.save_all(released)
    end

    let(:reloaded) { described_class.new(data_dir: data_dir) }

    it 'writes one entry per version with its platforms, and names the latest in the metadata' do
      text = File.read(File.join(data_dir, 'versions.yaml'))
      expect(text).to include('latest_version: 1.19.1', 'tag_name: v1.19.1', 'filename: metanorma-linux-musl-x86_64.tgz')
      expect(reloaded.count).to eq(2)
      expect(reloaded.latest.version).to eq('1.19.1')
      expect(reloaded.latest.platforms.size).to eq(11)
    end

    it 'reads a version by its number and by its tag' do
      expect(reloaded.find('1.19.0').tag_name).to eq('v1.19.0')
      expect(reloaded.find('v1.19.1')).to eq(reloaded.latest)
      expect(reloaded.find('9.9.9')).to be_nil
    end

    it 'resolves the download URL of a platform, its variant and its format' do
      latest = reloaded.latest
      expect(latest.download_url(name: 'linux', arch: 'arm64', format: 'tgz')).to end_with('/metanorma-linux-arm64.tgz')
      expect(latest.download_url(name: 'linux', arch: 'x86_64', variant: 'musl',
                                 format: 'tgz')).to end_with('/metanorma-linux-musl-x86_64.tgz')
      expect(latest.download_url(name: 'windows', arch: 'x86_64',
                                 format: 'exe')).to end_with('/metanorma-windows-x86_64.exe')
      expect(latest.download_url(name: 'windows', arch: 'x86_64', format: 'msi')).to be_nil
    end

    it 'lists the platforms and the architectures a release states' do
      latest = reloaded.latest
      expect(latest.available_platforms).to eq(%w[darwin linux macos windows])
      expect(latest.available_arches_for('linux')).to eq(%w[arm64 x86_64])
    end
  end

  describe 'an architecture the asset spells the other way' do
    let(:released) do
      Mnenv::BinaryVersion.new(
        version: '1.14.4',
        platforms: [{ 'name' => 'linux', 'arch' => 'aarch64', 'format' => 'tgz',
                      'filename' => 'metanorma-linux-aarch64.tgz', 'url' => 'u' }]
      )
    end

    it 'is found for a machine that names it arm64' do
      reloaded = described_class.new(data_dir: data_dir)
      reloaded.save(released)
      found = described_class.new(data_dir: data_dir).latest.find_platform(name: 'linux', arch: 'arm64', format: 'tgz')
      expect(found['url']).to eq('u')
    end
  end

  describe 'a directory that holds no file' do
    let(:live_repository_class) do
      releases = packed_releases
      fixture_fetcher = Class.new(Mnenv::Binary::Fetcher) do
        define_method(:fetch_all) { versions_from(releases) }
      end
      Class.new(described_class) do
        define_method(:live_fetcher) { fixture_fetcher.new(repository: self) }
      end
    end

    it 'reads the releases live and keeps them in memory' do
      live = live_repository_class.new(data_dir: data_dir)
      expect(live.latest.version).to eq('1.19.1')
      expect(File.exist?(File.join(data_dir, 'versions.yaml'))).to be(false)
    end
  end
end
